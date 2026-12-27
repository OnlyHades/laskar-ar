# Membaca GLB (posisi, segitiga, rangka) dengan numpy saja.
import json, struct
import numpy as np

JENIS = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
LEBAR = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def q_mat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


class Glb:
    def __init__(self, jalur):
        d = open(jalur, 'rb').read()
        n = struct.unpack('<I', d[12:16])[0]
        self.j = json.loads(d[20:20 + n])
        self.b = d[20 + n + 8:]
        self.simpul = self.j['nodes']
        self.induk = {}
        for i, s in enumerate(self.simpul):
            for a in s.get('children', []):
                self.induk[a] = i
        self.nama = {s.get('name', str(i)): i for i, s in enumerate(self.simpul)}

    def larik(self, i):
        a = self.j['accessors'][i]
        v = self.j['bufferViews'][a['bufferView']]
        t = np.dtype(JENIS[a['componentType']])
        l = LEBAR[a['type']]
        awal = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        langkah = v.get('byteStride', 0)
        if langkah and langkah != t.itemsize * l:
            h = np.stack([np.frombuffer(self.b, t, l, awal + k * langkah) for k in range(a['count'])])
        else:
            h = np.frombuffer(self.b, t, a['count'] * l, awal).reshape(a['count'], l)
        if a.get('normalized'):
            h = h / np.iinfo(t).max
        return h

    def lokal(self, i):
        s = self.simpul[i]
        m = np.eye(4)
        if 'matrix' in s:
            return np.array(s['matrix'], float).reshape(4, 4).T
        m[:3, :3] = q_mat(s.get('rotation', [0, 0, 0, 1])) * np.array(s.get('scale', [1, 1, 1]))[None, :]
        m[:3, 3] = s.get('translation', [0, 0, 0])
        return m

    def dunia(self, i):
        m = self.lokal(i)
        while i in self.induk:
            i = self.induk[i]
            m = self.lokal(i) @ m
        return m

    def jala(self, i):
        """Posisi (di ruang dunia) dan segitiga sebuah simpul."""
        P, F, n = [], [], 0
        m = self.dunia(i)
        for p in self.j['meshes'][self.simpul[i]['mesh']]['primitives']:
            v = self.larik(p['attributes']['POSITION']).astype(float)
            f = self.larik(p['indices']).reshape(-1, 3).astype(int)
            P.append(v @ m[:3, :3].T + m[:3, 3])
            F.append(f + n)
            n += len(v)
        return np.concatenate(P), np.concatenate(F)

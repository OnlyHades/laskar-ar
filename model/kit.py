# Alat bantu membuat senjata di Blender (tanpa layar).
# Koordinat dalam milimeter: x kanan, y maju ke moncong, z atas. Poros laras di x=0, z=0.
import bpy, bmesh, math, os
from mathutils import Vector, Matrix

MM = 0.001


def bersih():
    bpy.ops.wm.read_factory_settings(use_empty=True)


class Kit:
    """Mengumpulkan bagian per kelompok gerak (Badan, Magasin, Baut, ...)."""

    def __init__(self, nama):
        self.nama = nama
        self.kel = {}
        self.titik = {}
        self.tulisan = []   # (teks, y, z, tinggi, sisi)
        self.garis = []     # ([(y, z), ...], lebar, sisi)
        self.aktif = 'Badan'

    # ---------- dasar ----------
    def _obj(self, nama, bm, mat, bevel=0.0, seg=2, sudut=35, halus=40, daftar=True):
        me = bpy.data.meshes.new(nama)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(nama, me)
        bpy.context.scene.collection.objects.link(ob)
        ob['mat'] = mat
        ob['halus'] = halus
        if bevel > 0:
            m = ob.modifiers.new('bevel', 'BEVEL')
            m.width = bevel
            m.segments = seg
            m.limit_method = 'ANGLE'
            m.angle_limit = math.radians(sudut)
            m.harden_normals = False
            m.use_clamp_overlap = True
        if daftar:
            self.kel.setdefault(self.aktif, []).append(ob)
        return ob

    def prof(self, nama, pts, w, mat, bevel=0.8, seg=2, x=0.0, lubang=(), daftar=True, sudut=35, halus=40):
        """Tarik bentuk samping (y, z) selebar w."""
        bm = bmesh.new()
        loops = [pts] + list(lubang)
        semua = []
        for lp in loops:
            vs = [bm.verts.new((x - w / 2, p[0], p[1])) for p in lp]
            es = [bm.edges.new((vs[i], vs[(i + 1) % len(vs)])) for i in range(len(vs))]
            semua += es
        if len(loops) == 1:
            bm.faces.new(list(bm.verts))
        else:
            bmesh.ops.triangle_fill(bm, edges=semua, use_beauty=True, use_dissolve=True)
        f = list(bm.faces)
        r = bmesh.ops.extrude_face_region(bm, geom=f)
        vs = [v for v in r['geom'] if isinstance(v, bmesh.types.BMVert)]
        bmesh.ops.translate(bm, vec=(w, 0, 0), verts=vs)
        return self._obj(nama, bm, mat, bevel, seg, sudut, halus, daftar)

    def kotak(self, nama, y0, y1, z0, z1, w, mat, bevel=0.6, x=0.0, seg=2, daftar=True):
        return self.prof(nama, [(y0, z0), (y1, z0), (y1, z1), (y0, z1)], w, mat, bevel, seg, x, daftar=daftar)

    def lathe(self, nama, pr, mat, x=0.0, z=0.0, n=32, sumbu='y', pusat=None, tutup=True, daftar=True, halus=40, bevel=0.0):
        """Benda bulat. pr = [(sepanjang, jari2), ...]."""
        bm = bmesh.new()
        cincin = []
        for (t, r) in pr:
            ring = []
            for i in range(n):
                a = 2 * math.pi * (i + 0.5) / n
                c, s = math.cos(a) * r, math.sin(a) * r
                if sumbu == 'y':
                    p = (x + c, t, z + s)
                elif sumbu == 'x':
                    p = (t, x + c, z + s)      # x = posisi y untuk sumbu x
                else:
                    p = (x + c, z + s, t)      # z = posisi y untuk sumbu z
                ring.append(bm.verts.new(p))
            cincin.append(ring)
        for a, b in zip(cincin, cincin[1:]):
            for i in range(n):
                j = (i + 1) % n
                bm.faces.new((a[i], a[j], b[j], b[i]))
        if tutup:
            if pr[0][1] > 1e-4:
                bm.faces.new(cincin[0])
            if pr[-1][1] > 1e-4:
                bm.faces.new(cincin[-1])
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        return self._obj(nama, bm, mat, bevel, 2, 35, halus, daftar)

    def tabung(self, nama, y0, y1, r, mat, x=0.0, z=0.0, n=32, c=0.6, daftar=True, r2=None):
        r2 = r if r2 is None else r2
        return self.lathe(nama, [(y0, r - c), (y0 + c, r), (y1 - c, r2), (y1, r2 - c)], mat, x, z, n, daftar=daftar)

    def pena(self, nama, y, z, r, w, mat, n=20, c=0.5, daftar=True, x=0.0):
        """Silinder melintang (sumbu x)."""
        return self.lathe(nama, [(x - w / 2, r - c), (x - w / 2 + c, r), (x + w / 2 - c, r), (x + w / 2, r - c)], mat, y, z, n, 'x', daftar=daftar)

    def sekrup(self, nama, y, z, r, sisi, x, mat='baja', bentuk='minus', t=1.2):
        o = self.pena(nama, y, z, r, t, mat, 20, 0.35, x=x + sisi * t / 2)
        if bentuk == 'minus':
            c = self.kotak('c', y - r, y + r, z - r * 0.16, z + r * 0.16, 1.2, mat, 0, x=x + sisi * t, daftar=False)
            self.potong(o, c)
        elif bentuk == 'hex':
            c = self.lathe('c', [(-0.8, r * 0.5), (0.8, r * 0.5)], mat, y, z, 6, 'x', daftar=False)
            c.data.transform(Matrix.Translation((x + sisi * t, 0, 0)))
            self.potong(o, c)
        return o

    def loft(self, nama, sek, mat, n=28, bevel=0.0, daftar=True, halus=50, tutup=True):
        """Bentuk organik. sek = [(pusat(x,y,z), arah_u, arah_v, a, b, pangkat), ...]"""
        bm = bmesh.new()
        cincin = []
        for (p, u, v, a, b, e) in sek:
            p, u, v = Vector(p), Vector(u).normalized(), Vector(v).normalized()
            ring = []
            for i in range(n):
                t = 2 * math.pi * (i + 0.5) / n
                c, s = math.cos(t), math.sin(t)
                cu = math.copysign(abs(c) ** (2 / e), c) * a
                sv = math.copysign(abs(s) ** (2 / e), s) * b
                ring.append(bm.verts.new(p + u * cu + v * sv))
            cincin.append(ring)
        for a, b in zip(cincin, cincin[1:]):
            for i in range(n):
                j = (i + 1) % n
                bm.faces.new((a[i], a[j], b[j], b[i]))
        if tutup:
            bm.faces.new(cincin[0])
            bm.faces.new(cincin[-1])
        return self._obj(nama, bm, mat, bevel, 2, 40, halus, daftar)

    def gagang(self, nama, sek, mat, n=32, bevel=1.2, **kw):
        """Bentuk memanjang di bidang samping. sek = [(y_depan, z_depan, y_belakang, z_belakang, setengah_lebar, pangkat)]"""
        s = []
        for (y1, z1, y0, z0, hw, e) in sek:
            d = Vector((0, y1 - y0, z1 - z0))
            s.append(((0, (y0 + y1) / 2, (z0 + z1) / 2), (1, 0, 0), d, hw, d.length / 2, e))
        return self.loft(nama, s, mat, n, bevel, **kw)

    # ---------- olah ----------
    def jadikan(self, ob):
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        ob.modifiers.clear()
        ob.data = me
        return ob

    def potong(self, ob, *alat, mode='DIFFERENCE', bevel=0.0, seg=1):
        # simpan bentuk tanpa bevel: bevel besar kadang membuat hasil potongan kosong
        simpan = [(m.width, m.segments, m.angle_limit) for m in ob.modifiers if m.type == 'BEVEL']
        mentah = ob.data.copy() if simpan else None
        self.jadikan(ob)

        def iris():
            for a in alat:
                semula = ob.data
                for pemecah in ('EXACT', 'MANIFOLD', 'FLOAT'):
                    ob.data = semula
                    m = ob.modifiers.new('b', 'BOOLEAN')
                    m.operation = mode
                    m.solver = pemecah
                    m.object = a
                    self.jadikan(ob)
                    if len(ob.data.polygons) >= len(semula.polygons) * 0.5:
                        break
                else:
                    ob.data = semula
                    print('POTONG GAGAL', ob.name)
        awal = len(ob.data.polygons)
        iris()
        lagi = None
        if len(ob.data.polygons) < min(12, awal) and mentah is not None:
            ob.data = mentah
            iris()
            lagi = simpan[0]
        for a in alat:
            bpy.data.objects.remove(a, do_unlink=True)
        if lagi or bevel > 0:
            m = ob.modifiers.new('bevel', 'BEVEL')
            m.width = lagi[0] * 0.7 if lagi else bevel
            m.segments = lagi[1] if lagi else seg
            m.limit_method = 'ANGLE'
            m.angle_limit = lagi[2] if lagi else math.radians(40)
            m.use_clamp_overlap = True
        return ob

    def putar(self, ob, der, pusat, sumbu='X'):
        p = Vector(pusat)
        self.jadikan(ob)
        ob.data.transform(Matrix.Translation(p) @ Matrix.Rotation(math.radians(der), 4, sumbu) @ Matrix.Translation(-p))
        return ob

    def geser(self, ob, v):
        self.jadikan(ob)
        ob.data.transform(Matrix.Translation(Vector(v)))
        return ob

    def cermin(self, ob):
        """Salinan di sisi x negatif."""
        self.jadikan(ob)
        c = ob.copy()
        c.data = ob.data.copy()
        bpy.context.scene.collection.objects.link(c)
        c.data.transform(Matrix.Scale(-1, 4, Vector((1, 0, 0))))
        c.data.flip_normals()
        for k, v in self.kel.items():
            if ob in v:
                v.append(c)
                break
        return c

    # ---------- bagian baku ----------
    def rel(self, nama, y0, y1, zdasar, mat, putar=0.0, tebal=3.2, w=21.2, jarak=10.0, celah=5.2):
        """Rel Picatinny. putar = derajat keliling laras (0 atas, 90 kanan, 180 bawah)."""
        n = int((y1 - y0 + celah) // jarak)
        sisa = (y1 - y0) - (n * jarak - celah)
        pts = [(-w / 2, 2.6), (-w / 2 + 2.7, 5.4), (w / 2 - 2.7, 5.4), (w / 2, 2.6), (w / 2 - 2.6, 0), (-w / 2 + 2.6, 0)]
        obs = []
        bm = bmesh.new()

        def batang(ya, yb, pt):
            a = [bm.verts.new((p[0], ya, zdasar + tebal + p[1])) for p in pt]
            b = [bm.verts.new((p[0], yb, zdasar + tebal + p[1])) for p in pt]
            k = len(pt)
            bm.faces.new(a)
            bm.faces.new(b)
            for i in range(k):
                bm.faces.new((a[i], a[(i + 1) % k], b[(i + 1) % k], b[i]))
        for i in range(n):
            ya = y0 + sisa / 2 + i * jarak
            batang(ya, ya + jarak - celah, pts)
        batang(y0, y1, [(-w / 2 + 2.9, 2.2), (w / 2 - 2.9, 2.2), (w / 2 - 2.9, -tebal), (-w / 2 + 2.9, -tebal)])
        o = self._obj(nama, bm, mat, 0.35, 1)
        if putar:
            self.putar(o, putar, (0, 0, 0), 'Y')
        return o

    def lengkung(self, pusat, r, a0, a1, n):
        return [(pusat[0] + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), pusat[1] + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def tumpul(pts, r, n=4):
    """Membulatkan sudut poligon. r angka atau daftar per titik."""
    hasil = []
    k = len(pts)
    for i in range(k):
        rr = r[i] if isinstance(r, (list, tuple)) else r
        p, a, b = Vector(pts[i]), Vector(pts[i - 1]), Vector(pts[(i + 1) % k])
        u, v = (a - p), (b - p)
        lu, lv = u.length, v.length
        if rr <= 0 or lu < 1e-6 or lv < 1e-6:
            hasil.append(tuple(p))
            continue
        u, v = u / lu, v / lv
        cosv = max(-1, min(1, u.dot(v)))
        sud = math.acos(cosv)
        if sud > math.radians(176):
            hasil.append(tuple(p))
            continue
        t = min(rr / math.tan(sud / 2), lu * 0.48, lv * 0.48)
        for j in range(n + 1):
            s = j / n
            q = (p + u * t) * (1 - s) ** 2 + p * 2 * s * (1 - s) + (p + v * t) * s ** 2
            hasil.append(tuple(q))
    return hasil


def busur_mag(p0, sudut0, jari, panjang, tebal, n=10):
    """Garis tengah magasin melengkung: kembalikan (sisi depan, sisi belakang)."""
    # p0 = tengah atas; sudut0 = arah turun (derajat dari -z ke +y); jari = kelengkungan (0 = lurus)
    depan, belakang = [], []
    y, z, a = p0[0], p0[1], math.radians(sudut0)
    ds = panjang / n
    for i in range(n + 1):
        d = Vector((math.sin(a), -math.cos(a)))
        s = Vector((math.cos(a), math.sin(a)))
        depan.append((y + s.x * tebal / 2, z + s.y * tebal / 2))
        belakang.append((y - s.x * tebal / 2, z - s.y * tebal / 2))
        y += d.x * ds
        z += d.y * ds
        if jari:
            a += ds / jari
    return depan, belakang

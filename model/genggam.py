# Pemecah genggaman: mencari letak telapak dan lekuk tiap ruas jari sampai sarung tangan menempel di benda
# tanpa menembusnya. Hasilnya dipakai permainan lewat game/skrip/genggaman.gd.
# py -3 genggam.py [id,id] [jangkar,jangkar]
import json, math, os, sys, time
import numpy as np
from scipy import ndimage
from scipy.optimize import least_squares
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import Glb, q_mat

DI = os.path.dirname(os.path.abspath(__file__))
ASET = os.path.join(DI, '..', 'game', 'aset')
KELUAR = os.path.join(DI, 'hasil', 'genggaman.json')
JARI = ['Telunjuk', 'Tengah', 'Manis', 'Kecil', 'Jempol']
# urutan angka pose: tiap jari (lekuk1, lekuk2, lekuk3, renggang), jempol (lekuk1, putar, renggang, lekuk2, lekuk3)
NP = 21
R = math.radians


def rx(a):
    c, s = np.cos(a), np.sin(a)
    o, i = np.zeros_like(a), np.ones_like(a)
    return np.stack([i, o, o, o, c, -s, o, s, c], -1).reshape(a.shape + (3, 3))


def ry(a):
    c, s = np.cos(a), np.sin(a)
    o, i = np.zeros_like(a), np.ones_like(a)
    return np.stack([c, o, s, o, i, o, -s, o, c], -1).reshape(a.shape + (3, 3))


def rz(a):
    c, s = np.cos(a), np.sin(a)
    o, i = np.zeros_like(a), np.ones_like(a)
    return np.stack([c, -s, o, s, c, o, o, o, i], -1).reshape(a.shape + (3, 3))


def rotvec(v):
    """Vektor putar (B,3) -> matriks (B,3,3)."""
    t = np.linalg.norm(v, axis=-1)[:, None, None] + 1e-12
    k = v / t[:, :, 0]
    K = np.zeros((len(v), 3, 3))
    K[:, 0, 1], K[:, 0, 2], K[:, 1, 0] = -k[:, 2], k[:, 1], k[:, 2]
    K[:, 1, 2], K[:, 2, 0], K[:, 2, 1] = -k[:, 0], -k[:, 1], k[:, 0]
    return np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * (K @ K)


class Tangan:
    def __init__(self, sisi):
        self.s = -1.0 if sisi == 'kiri' else 1.0
        g = Glb(os.path.join(ASET, 'tangan', 'tangan_%s.glb' % sisi))
        sk = g.j['skins'][0]
        self.sendi = sk['joints']
        nm = [g.simpul[i]['name'] for i in self.sendi]
        self.ke = {n: i for i, n in enumerate(nm)}
        ibm = g.larik(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
        self.lokal = np.stack([g.lokal(i) for i in self.sendi])
        self.induk = [self.ke.get(g.simpul[g.induk[i]].get('name'), -1) if i in g.induk else -1 for i in self.sendi]
        m = next(n for n in g.simpul if 'mesh' in n and 'skin' in n)
        P, F, N, W, J, n = [], [], [], [], [], 0
        for p in g.j['meshes'][m['mesh']]['primitives']:
            a = p['attributes']
            v = g.larik(a['POSITION']).astype(float)
            P.append(v)
            N.append(g.larik(a['NORMAL']).astype(float))
            W.append(g.larik(a['WEIGHTS_0']).astype(float))
            J.append(g.larik(a['JOINTS_0']).astype(int))
            F.append(g.larik(p['indices']).reshape(-1, 3).astype(int) + n)
            n += len(v)
        self.P, self.N, self.W, self.J, self.F = map(np.concatenate, (P, N, W, J, F))
        self.W /= self.W.sum(1, keepdims=True)
        B = len(nm)
        w = np.zeros((len(self.P), B))
        np.add.at(w, (np.arange(len(self.P))[:, None], self.J), self.W)
        self.w = w
        # matriks: titik tiap tulang di ruang ikat
        h = np.c_[self.P, np.ones(len(self.P))]
        self.ikat = np.einsum('bij,nj->nbi', ibm, h)[:, :, :3]
        self._cepat = {}
        self._contoh()

    def _contoh(self):
        P, N, w, ke = self.P, self.N, self.w, self.ke
        lengan = w[:, ke['Lengan']]
        # satu titik tiap kotak 4,5 mm
        k = np.floor(P / 0.0065).astype(int)
        _, i = np.unique(k, axis=0, return_index=True)
        i = i[lengan[i] < 0.35]
        self.kulit = i
        self.bobot_kulit = np.where(w[i, ke['Tangan']] > 0.6, 0.7, 1.0)
        G = self.fk(np.zeros((1, NP)))[0]
        self.bantal, self.jenis = [], []
        for f, nama in enumerate(JARI):
            for j in range(3):
                b = ke['%s%d' % (nama, j + 1)]
                g = G[b]
                ujung = G[ke['%s%d' % (nama, j + 2)]][:3, 3] if j < 2 else None
                r = (P - g[:3, 3]) @ g[:3, :3]
                pj = np.linalg.norm(ujung - g[:3, 3]) if j < 2 else 0.024
                for bag in ((0.35, 0.70) if j < 2 else (0.30, 0.70)):
                    c = (w[:, b] > 0.55) & (np.abs(r[:, 1] - pj * bag) < 0.004) & (np.abs(r[:, 0]) < 0.0045) & (r[:, 2] > 0) & (((N @ g[:3, 2])) > 0.6)
                    q = np.where(c)[0]
                    if len(q):
                        q = q[np.argmin(np.abs(r[q, 0]) + np.abs(r[q, 1] - pj * bag))]
                        self.bantal.append(q)
                        self.jenis.append((f, j))
        # telapak: titik berjarak sekitar 11 mm yang menghadap -Z
        c = np.where((w[:, ke['Tangan']] > 0.55) & (N[:, 2] < -0.6) & (P[:, 1] < -0.012 * 0.94) & (P[:, 1] > -0.098 * 0.94))[0]
        k = np.floor(P[c][:, :2] / 0.011).astype(int)
        _, q = np.unique(k, axis=0, return_index=True)
        self.telapak = c[q]
        # sela antara jempol dan telunjuk
        arah = np.array([0.30 * self.s, -0.62, -0.72])
        x = P[:, 0] * self.s
        c = np.where((x > 0.013) & (x < 0.036) & (P[:, 1] < -0.040) & (P[:, 1] > -0.074) & (N @ arah > 0.72) & (w[:, ke['Telunjuk1']] < 0.6))[0]
        k = np.floor(P[c] / 0.008).astype(int)
        _, q = np.unique(k, axis=0, return_index=True)
        self.sela = c[q]

    def fk(self, a):
        """a (B,21) radian -> matriks dunia tiap sendi (B,J,4,4) di ruang tangan."""
        B = len(a)
        n = len(self.sendi)
        put = {}
        s = self.s
        for f, nama in enumerate(JARI):
            if f < 4:
                q = a[:, f * 4:f * 4 + 4]
                put[nama + '1'] = rz(q[:, 3] * s) @ rx(q[:, 0])
                put[nama + '2'] = rx(q[:, 1])
                put[nama + '3'] = rx(q[:, 2])
            else:
                q = a[:, 16:21]
                put[nama + '1'] = rz(q[:, 2] * s) @ ry(q[:, 1] * s) @ rx(q[:, 0])
                put[nama + '2'] = rx(q[:, 3])
                put[nama + '3'] = rx(q[:, 4])
        G = [None] * n

        def cari(i):
            if G[i] is not None:
                return G[i]
            L = np.repeat(self.lokal[i][None], B, 0)
            nm = next(k for k, v in self.ke.items() if v == i)
            if nm in put:
                L[:, :3, :3] = L[:, :3, :3] @ put[nm]
            G[i] = L if self.induk[i] < 0 else cari(self.induk[i]) @ L
            return G[i]
        for i in range(n):
            cari(i)
        return np.stack(G, 1)

    def kulitkan(self, G, idx):
        """Titik idx setelah jari dilekukkan (B,len,3)."""
        w = self.w[idx]
        kunci = (len(idx), int(idx[0]), int(idx[-1]))
        if kunci not in self._cepat:
            # empat tulang terberat saja, dijadikan satu perkalian matriks
            q = np.argsort(-w, 1)[:, :4]
            ww = np.take_along_axis(w, q, 1)
            ww /= ww.sum(1, keepdims=True)
            h = np.concatenate([self.ikat[idx], np.ones((len(idx), w.shape[1], 1))], 2)
            A = np.zeros((len(idx), w.shape[1], 4))
            r = np.arange(len(idx))[:, None]
            A[r, q] = h[r, q] * ww[:, :, None]
            self._cepat[kunci] = A.reshape(len(idx), -1)
        B = len(G)
        return (self._cepat[kunci] @ G[:, :, :3, :].transpose(1, 3, 0, 2).reshape(-1, B * 3)).reshape(len(idx), B, 3).transpose(1, 0, 2)


class Benda:
    """Medan jarak bertanda dari kumpulan segitiga."""
    def __init__(self, jala, pusat, jari=0.135, h=0.0015):
        self.h, self.asal = h, np.asarray(pusat) - jari
        n = int(2 * jari / h)
        self.n = n
        K = np.zeros((n, n, n), bool)
        for P, F in jala:
            T = P[F]
            lo, hi = T.min(1), T.max(1)
            T = T[((hi > self.asal) & (lo < self.asal + 2 * jari)).all(1)]
            e = np.max([np.linalg.norm(T[:, i] - T[:, j], axis=1) for i, j in ((0, 1), (1, 2), (2, 0))], axis=0)
            m = np.maximum(1, np.ceil(e / (h * 0.7))).astype(int)
            for k in np.unique(m):
                t = T[m == k]
                i, j = np.meshgrid(np.arange(k + 1), np.arange(k + 1), indexing='ij')
                q = (i + j) <= k
                b = np.stack([i[q], j[q], k - i[q] - j[q]], 1) / k
                for s in range(0, len(t), max(1, 400000 // len(b))):
                    x = np.einsum('bk,tkd->tbd', b, t[s:s + max(1, 400000 // len(b))]).reshape(-1, 3)
                    v = np.floor((x - self.asal) / h).astype(int)
                    v = v[((v >= 0) & (v < n)).all(1)]
                    K[v[:, 0], v[:, 1], v[:, 2]] = True
        lab, _ = ndimage.label(~K)
        tepi = np.unique(np.concatenate([lab[0].ravel(), lab[-1].ravel(), lab[:, 0].ravel(), lab[:, -1].ravel(), lab[:, :, 0].ravel(), lab[:, :, -1].ravel()]))
        luar = np.isin(lab, tepi[tepi > 0])
        d = ndimage.distance_transform_edt(luar) - ndimage.distance_transform_edt(~luar)
        self.d = ndimage.gaussian_filter((d - np.sign(d) * 0.5) * h, 0.6).astype(np.float32)

    def jarak(self, x):
        s = x.shape[:-1]
        q = ((x.reshape(-1, 3) - self.asal) / self.h - 0.5).T
        r = ndimage.map_coordinates(self.d, q, order=1, mode='nearest')
        # di luar kotak: tambah jarak ke kotaknya
        lewat = np.maximum(0, np.maximum(-q, q - (self.n - 1))).max(0) * self.h
        return (r + lewat).reshape(s)


def genggam(c, jari, telapak, tebal=0.02, maju=0.073):
    f = np.array(jari, float)
    f /= np.linalg.norm(f)
    p = np.array(telapak, float)
    p -= f * p.dot(f)
    p /= np.linalg.norm(p)
    B = np.stack([np.cross(f, p), -f, -p], 1)
    return B, np.array(c, float) - f * maju - p * (tebal + 0.013)


def pose(tel, ten, man, kec, jem):
    """derajat -> 21 angka radian"""
    a = []
    for x in (tel, ten, man, kec):
        a += list(x) + ([0] if len(x) == 3 else [])
    a += list(jem)
    return np.radians(np.array(a, float))


BAWAH = pose((-12, 0, 0, -14), (-12, 0, 0, -8), (-12, 0, 0, -12), (-12, 0, 0, -16), (-25, -35, -35, -10, -10))
ATAS = pose((92, 105, 72, 14), (95, 108, 72, 8), (98, 108, 72, 8), (98, 108, 72, 12), (55, 40, 40, 62, 72))


def pecahkan(t, b, awal, p0, w_telapak=1.0, w_jari=(1, 1, 1, 1, 1), sasaran=(), kunci=None, siku=None, w_arah=1.0, w_letak=1.0,
             w_pose=1.0, tekan=0.0006, putar_kunci=False, ulang=6, tol=0.0008, cerita='', w_sela=0.0, mirip=((1, 2), (2, 3)), w_mirip=1.6):
    """awal=(B,o). sasaran=[(jari, ruas, titik, bobot, arah atau None)]. kunci: indeks pose yang tidak boleh berubah."""
    B0, o0 = awal
    kunci = set(kunci or [])
    bebas = [i for i in range(NP) if i not in kunci]
    kaki = [] if putar_kunci else list(range(6))
    bt = np.array(t.bantal)
    wj = np.array([w_jari[f] * (0.75 if j == 0 else 1.0 if j == 1 else 1.25) for f, j in t.jenis])
    ujung = {(f, j): k for k, (f, j) in enumerate(t.jenis)}
    idx = np.concatenate([bt, t.telapak, t.sela, t.kulit])
    nb, nt, ns = len(bt), len(t.telapak), len(t.sela)
    tulang = [(t.ke['%s%d' % (JARI[f], j + 1)]) for f in range(5) for j in range(3)]

    def buka(x):
        B = len(x)
        g = np.zeros((B, 6))
        a = np.repeat(p0[None], B, 0)
        n = len(kaki)
        if n:
            g[:] = x[:, :6]
        a[:, bebas] = x[:, n:]
        return g, a

    def hitung(x):
        g, a = buka(x)
        M = rotvec(g[:, 3:] ) @ B0
        o = o0 + g[:, :3] * 0.01
        G = t.fk(a)
        p = t.kulitkan(G, idx)
        p = np.einsum('Bij,Bkj->Bki', M, p) + o[:, None]
        d = b.jarak(p)
        r = []
        c = 0.010
        db = d[:, :nb] + tekan
        r.append(c * np.tanh(db / c) * 1000 * 0.55 * wj)
        dt = d[:, nb:nb + nt] + tekan
        c2 = 0.012
        r.append(c2 * np.tanh(dt / c2) * 1000 * 0.42 * w_telapak * math.sqrt(26 / nt))
        ds = d[:, nb + nt:nb + nt + ns] + tekan
        if w_sela:
            r.append(0.020 * np.tanh(ds / 0.020) * 1000 * 0.9 * w_sela * math.sqrt(4 / ns))
        dk = d[:, nb + nt + ns:]
        r.append(np.maximum(0, -dk - tol) * 1000 * 1.6 * t.bobot_kulit)
        # sendi: batas, bentuk wajar, ruas ujung ikut ruas tengah, jari bersebelahan mirip
        r.append(np.maximum(0, a - ATAS) * 40)
        r.append(np.maximum(0, BAWAH - a) * 40)
        w = np.array(([1.1, 1.0, 1.0, 7.0] * 4) + [2.5, 3.0, 3.0, 2.0, 2.0]) * w_pose
        r.append((a - p0) * w)
        for f in range(4):
            r.append(((a[:, f * 4 + 2] - 0.62 * a[:, f * 4 + 1]) * 4.0)[:, None])
        for f in mirip:
            r.append((a[:, f[0] * 4:f[0] * 4 + 3] - a[:, f[1] * 4:f[1] * 4 + 3]) * w_mirip)
        # jempol tidak menembus jari lain, jari bersebelahan tidak saling tindih (kapsul)
        T = np.stack([G[:, i, :3, 3] for i in tulang], 1).reshape(len(x), 5, 3, 3)
        U = np.stack([G[:, tulang[f * 3 + 2], :3, 3] + G[:, tulang[f * 3 + 2], :3, 1] * 0.020 for f in range(5)], 1)
        s = np.concatenate([T, U[:, :, None]], 2)       # (B,5,4,3)
        L = np.stack([s[:, :, i] * (1 - u) + s[:, :, i + 1] * u for i in range(3) for u in (0.15, 0.4, 0.65, 0.9)], 2)
        jp = L[:, 4, 4:]
        for f in range(4):
            dd = np.linalg.norm(jp[:, :, None] - L[:, f][:, None], axis=-1).min(2)
            r.append(np.maximum(0, 0.0165 - dd) * 1000 * 0.8)
        for f in range(3):
            dd = np.linalg.norm(L[:, f][:, 4:, None] - L[:, f + 1][:, None], axis=-1).min(2)
            r.append(np.maximum(0, 0.0148 - dd) * 1000 * 0.5)
        for (f, j, q, bb, ar) in sasaran:
            k = ujung[(f, j)]
            r.append((p[:, k] - np.asarray(q)) * 1000 * bb)
            if ar is not None:
                n = np.einsum('Bij,Bj->Bi', M, G[:, t.ke['%s%d' % (JARI[f], j + 1)], :3, 2])
                r.append((n - np.asarray(ar)) * 6.0 * bb)
        if len(kaki):
            r.append(g[:, :3] * np.array([1, 1, 1]) * 0.9 * w_letak)
            r.append(g[:, 3:] * 9.0 * w_arah)
        if siku is not None:
            ls = np.asarray(siku) - o
            ls /= np.linalg.norm(ls, axis=1, keepdims=True)
            c_ = np.einsum('Bi,Bi->B', ls, M[:, :, 1])
            r.append((np.maximum(0, math.cos(R(36)) - c_) * 32)[:, None])
        return np.concatenate([q.reshape(len(x), -1) for q in r], 1)

    n = len(kaki) + len(bebas)

    def f1(x):
        return hitung(x[None])[0]

    def jac(x):
        e = 1e-3
        X = np.repeat(x[None], n + 1, 0)
        X[np.arange(n), np.arange(n)] += e
        Y = hitung(X)
        return ((Y[:n] - Y[n]) / e).T

    rng = np.random.default_rng(7)
    baik = None
    for u in range(ulang):
        x0 = np.zeros(n)
        x0[len(kaki):] = p0[bebas]
        if u:
            if kaki:
                x0[:3] = rng.normal(0, 0.7, 3)
                x0[3:6] = rng.normal(0, 0.10, 3)
            x0[len(kaki):] *= rng.uniform(0.65, 1.15)
        h = least_squares(f1, x0, jac, method='trf', max_nfev=45, x_scale='jac', loss='linear', ftol=2e-4, xtol=1e-4)
        if baik is None or h.cost < baik.cost:
            baik = h
    g, a = buka(baik.x[None])
    M = (rotvec(g[:, 3:]) @ B0)[0]
    o = o0 + g[0, :3] * 0.01
    p = t.kulitkan(t.fk(a), idx) @ M.T + o
    d = b.jarak(p)[0] * 1000
    db = d[:nb]
    lapor = 'biaya %5.0f  tembus %4.1f mm  bantal jari %2d/%2d  telapak %2d/%2d  sela %4.1f mm' % (
        baik.cost, max(0, -d[nb + nt + ns:].min()), (db < 2).sum(), nb, (d[nb:nb + nt] < 2.5).sum(), nt, d[nb + nt:nb + nt + ns].mean())
    print('   %-26s %s' % (cerita, lapor), flush=True)
    return dict(M=M, o=o, a=a[0], biaya=float(baik.cost), tembus=float(max(0, -d[nb + nt + ns:].min())), jarak=db)


def jala_tangan(t, h, luar=0.0):
    """Mesh tangan dalam pose hasil, untuk dijadikan penghalang tangan satunya."""
    i = np.arange(len(t.P))
    p = t.kulitkan(t.fk(h['a'][None]), i)[0] @ h['M'].T + h['o']
    f = t.F[(t.w[t.F, t.ke['Lengan']] < 0.5).all(1)]
    return p, f


def simpan(h):
    M, o = h['M'], h['o']
    # kolom-kolom basis lalu letak; jari dalam derajat
    return dict(t=[round(float(v), 5) for v in list(M.T.ravel()) + list(o)], p=[round(math.degrees(v), 1) for v in h['a']])

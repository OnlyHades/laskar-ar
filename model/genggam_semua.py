# Memecahkan semua genggaman (16 senjata, 3 granat) lalu menulis game/aset/tangan/genggaman.json
# py -3 genggam_semua.py [id,id|semua] [jangkar,jangkar]
import os
for _k in ('OPENBLAS_NUM_THREADS', 'OMP_NUM_THREADS', 'MKL_NUM_THREADS'):
    os.environ[_k] = '1'
from genggam import *
sys.path.insert(0, DI)

KA, KI = Tangan('kanan'), Tangan('kiri')
SIKU_KA, SIKU_KI = np.array([0.14, -0.33, 0.45]), np.array([-0.24, -0.34, 0.30])
PISTOL = ('glock20', 'm1911', 'deagle')
SEMUA = ['m4a1', 'm16a4', 'ak47', 'ak74m', 'ss2v1', 'awm', 'svd', 'm110', 'kar98k', 'mp5', 'ump45', 'aks74u', 'm870', 'glock20', 'm1911', 'deagle', 'granat', 'kilat', 'asap']

P_GAGANG = pose((16, 34, 20, 4), (58, 70, 42), (62, 72, 44), (66, 72, 44), (18, 0, 0, 22, 26))
P_DEPAN = pose((28, 44, 28, 3), (32, 48, 30), (36, 50, 30), (40, 50, 30, -3), (4, 0, 0, 14, 16))
P_MAG = pose((44, 52, 32), (46, 54, 32), (48, 54, 32), (50, 54, 32), (22, 0, 0, 20, 22))
P_DUKUNG = pose((52, 62, 36), (54, 62, 36), (56, 62, 36), (58, 62, 36), (6, 0, 0, 12, 12))
P_JEPIT = pose((48, 48, 28), (54, 54, 32), (62, 66, 40), (66, 70, 42), (26, 0, 0, 24, 24))
P_KAIT = pose((52, 62, 36), (56, 64, 38), (62, 68, 42), (66, 70, 44), (22, 0, 0, 24, 24))
P_SLIDE = pose((50, 42, 24), (52, 44, 26), (54, 46, 28), (56, 48, 30), (24, 0, 0, 18, 20))
P_BOLA = pose((36, 50, 32, 4), (40, 52, 32), (44, 54, 32), (48, 54, 34, -4), (20, 0, 0, 24, 26))


class Senjata:
    def __init__(self, id):
        self.id = id
        g = Glb(os.path.join(ASET, 'senjata', id + '.glb'))
        self.jala, self.titik, self.pusat, self.rapat = {}, {}, {}, {}
        for i, s in enumerate(g.simpul):
            n = s.get('name', '')
            if 'mesh' in s:
                self.jala[n] = g.jala(i)
                self.rapat[n] = rapat(self.jala[n])
                self.pusat[n] = g.dunia(i)[:3, 3]
            elif n.startswith('T_'):
                self.titik[n[2:]] = g.dunia(i)[:3, 3]

    def bag(self, *n):
        return [self.jala[x] for x in n if x in self.jala]

    def kotak(self, n):
        P = self.jala[n][0]
        return P.min(0), P.max(0)


def rapat(J, h=0.002):
    """Titik rapat di permukaan jala."""
    P, F = J
    T = P[F]
    e = np.max([np.linalg.norm(T[:, i] - T[:, j], axis=1) for i, j in ((0, 1), (1, 2), (2, 0))], axis=0)
    m = np.clip(np.ceil(e / h), 1, 60).astype(int)
    h_ = [P]
    for k in np.unique(m):
        i, j = np.meshgrid(np.arange(k + 1), np.arange(k + 1), indexing='ij')
        q = (i + j) <= k
        b = np.stack([i[q], j[q], k - i[q] - j[q]], 1) / k
        h_.append(np.einsum('bk,tkd->tbd', b, T[m == k]).reshape(-1, 3))
    return np.concatenate(h_)


def saring(P, **k):
    m = np.ones(len(P), bool)
    for a, (lo, hi) in k.items():
        i = 'xyz'.index(a)
        m &= (P[:, i] >= lo) & (P[:, i] <= hi)
    return P[m]


def sisi(s, y, z, kiri=True, r=0.004):
    """Letak permukaan samping badan pada tinggi y dan jarak z."""
    q = saring(s.rapat['Badan'], y=(y - r, y + r), z=(z - r, z + r))
    if not len(q):
        return -0.014 if kiri else 0.014
    return q[:, 0].min() if kiri else q[:, 0].max()


def kanan_gagang(s, H):
    c = s.titik['TanganKa']
    P = s.rapat['Pelatuk']
    lo, hi = P.min(0), P.max(0)
    y = lo[1] + (hi[1] - lo[1]) * 0.42
    q = saring(P, y=(y - 0.004, y + 0.004))
    z = q[:, 2].min()
    sentuh = np.array([0.0015, y, z])
    popor = s.id in ('kar98k', 'm870')
    if popor:
        # leher popor: jempol menyeberang di atasnya
        cal = [((0.12, -0.34, -0.95), (-1, -0.12, -0.10), 0.018), ((0.25, -0.30, -0.93), (-0.95, -0.10, -0.25), 0.018)]
        jp = np.array([0, hi[1] + 0.004, z + 0.062])
    elif s.id in PISTOL:
        # tangan lebih ke belakang gagang supaya jempol jatuh di sisi kiri rangka
        cal = [((0.36, 0.10, -0.93), (-0.93, 0, -0.36), -0.004), ((0.52, 0.10, -0.85), (-0.85, 0, -0.52), -0.004), ((0.44, 0.06, -0.90), (-0.90, 0, -0.44), 0.004)]
        jp = np.array([0, hi[1] + 0.002, z + 0.030])
    else:
        cal = [((0.05, 0.14, -1.0), (-1, 0, -0.05), 0.010), ((0.20, 0.14, -0.96), (-0.97, 0, -0.20), 0.010), ((0.20, 0.14, -0.96), (-0.97, 0, -0.20), 0.020)]
        jp = np.array([0, y + 0.000, z + 0.034])
    jp[0] = sisi(s, jp[1], jp[2])
    b = Benda(s.bag('Badan', 'Pelatuk', 'Baut', 'Palu') + (s.bag('Magasin') if s.id in PISTOL else []), c + np.array([0, 0.01, -0.01]))
    h = None
    for jr, tel, naik in cal:
        pis = s.id in PISTOL
        awal = genggam(c + np.array([-0.006 if pis else 0, naik, 0.016 if pis else 0.010]), jr, tel, 0.016, 0.066)
        h1 = pecahkan(KA, b, awal, P_GAGANG, w_telapak=1.2, w_jari=(0.0, 1.2, 1.2, 1.2, 0.9), siku=SIKU_KA, w_letak=0.3 if popor else 0.7, w_arah=0.6 if popor else (1.4 if pis else 2.4), w_sela=1.3 if popor or pis else 0.7, ulang=4,
                      mirip=((1, 2), (2, 3)), w_mirip=2.5,
                      sasaran=[(0, 2, sentuh, 0.9, (-0.30, 0.0, 0.95)), (4, 2, jp, 0.8 if pis else 0.35, (1, 0, 0))], cerita=s.id + ' pegang')
        if h is None or h1['biaya'] < h['biaya']:
            h = h1
    H['pegang'] = h
    # telunjuk saja: siaga di sisi badan, dan menarik pelatuk
    kunci = list(range(4, NP))
    pv = s.pusat['Pelatuk']
    a = -0.22
    r = sentuh - pv
    r2 = np.array([r[0], r[1] * math.cos(a) - r[2] * math.sin(a), r[1] * math.sin(a) + r[2] * math.cos(a)])
    b2 = Benda(s.bag('Badan'), c + np.array([0, 0.01, -0.01]))
    p0 = h['a'].copy()
    h2 = pecahkan(KA, b2, (h['M'], h['o']), p0, w_telapak=0, w_jari=(0, 0, 0, 0, 0), kunci=kunci, putar_kunci=True, ulang=3,
                  sasaran=[(0, 2, pv + r2, 2.0, None)], cerita=s.id + ' tekan')
    H['tekan'] = h2
    p1 = h['a'].copy()
    p1[:4] = np.radians([10, 14, 10, 0])
    # ujung telunjuk di atas pelindung pelatuk, menempel di sisi kanan badan
    tuju = np.array([0.0, hi[1] + 0.012, lo[2] - 0.030])
    B = s.rapat['Badan']
    q = saring(B, y=(tuju[1] - 0.012, tuju[1] + 0.012), z=(tuju[2] - 0.012, tuju[2] + 0.012))
    tuju[0] = q[:, 0].max() if len(q) else 0.014
    H['siaga'] = pecahkan(KA, b2, (h['M'], h['o']), p1, w_telapak=0, w_jari=(0.6, 0, 0, 0, 0), kunci=kunci, putar_kunci=True, ulang=4, w_pose=0.8,
                          sasaran=[(0, 2, tuju, 0.35, None)], cerita=s.id + ' siaga')


def kiri_depan(s, H):
    d = s.titik['TanganKi'].copy()
    if s.id in PISTOL:
        m = jala_tangan(KA, H['pegang'])
        b = Benda(s.bag('Badan', 'Baut', 'Magasin') + [m], d + np.array([-0.01, 0.01, -0.01]))
        awal = genggam(d + np.array([-0.024, -0.012, -0.010]), (0.40, -0.12, -1.0), (1.0, 0.0, 0.34), 0.024, 0.062)
        P = s.rapat['Pelatuk']
        yj, zj = P[:, 1].max() + 0.014, P[:, 2].min() - 0.004
        H['depan'] = pecahkan(KI, b, awal, P_DUKUNG, sasaran=[(4, 2, (sisi(s, yj, zj), yj, zj), 0.45, (1, 0, 0))], w_telapak=1.0, w_jari=(1, 1, 1, 0.8, 1), siku=SIKU_KI, w_letak=0.5, w_arah=0.7, mirip=((0, 1), (1, 2), (2, 3)), w_mirip=2.0, cerita=s.id + ' depan', tol=0.0012)
        return
    n = 'Pompa' if 'Pompa' in s.jala else 'Badan'
    if s.id in ('ak47', 'ak74m'):
        d[2] += 0.014
    b = Benda(s.bag('Badan', 'Pompa', 'Magasin', 'Tuas'), d + np.array([0, 0.01, 0]))
    best = None
    for jr, tl in (((0.50, 0.12, -1.0), (0.28, 1.0, 0.0)), ((0.62, 0.20, -0.85), (0.10, 1.0, 0.1)), ((0.38, 0.10, -1.0), (0.45, 0.9, 0.0))):
        awal = genggam(d + np.array([0.0, 0.000, 0.0]), jr, tl, 0.004, 0.072)
        h = pecahkan(KI, b, awal, P_DEPAN, w_telapak=1.2, mirip=((0, 1), (1, 2), (2, 3)), w_mirip=4.0, siku=SIKU_KI, w_letak=0.6, ulang=4, cerita=s.id + ' depan', tol=0.0010)
        if best is None or h['biaya'] < best['biaya']:
            best = h
    H['depan'] = best


def kiri_mag(s, H):
    lo, hi = s.kotak('Magasin')
    P = s.rapat['Magasin']
    if s.id == 'm870':
        b = Benda(s.bag('Magasin'), (lo + hi) / 2, 0.11)
        c = (lo + hi) / 2
        best = None
        for jr, tl in (((0.45, 0.35, -0.9), (0.55, 0.80, 0.2)), ((0.7, 0.30, -0.6), (0.3, 0.95, 0.1))):
            awal = genggam(c + np.array([0, -0.004, 0.01]), jr, tl, 0.010, 0.118)
            h = pecahkan(KI, b, awal, P_JEPIT, w_telapak=0, w_jari=(1, 1, 0.3, 0.1, 1.2), siku=SIKU_KI + [0, -0.05, 0], w_letak=0.4, w_arah=0.6,
                         sasaran=[(0, 2, c + [0.009, -0.006, -0.012], 0.6, None), (1, 2, c + [0.008, -0.007, 0.006], 0.5, None), (4, 2, c + [-0.010, 0.004, 0.006], 0.7, None)], cerita=s.id + ' peluru')
            if best is None or h['biaya'] < best['biaya']:
                best = h
        H['peluru'] = best
        return
    if s.id == 'kar98k':
        b = Benda(s.bag('Magasin'), (lo + hi) / 2, 0.12)
        c = np.array([0, hi[1] - 0.020, (lo[2] + hi[2]) / 2 + 0.008])
        awal = genggam(c + np.array([0, 0.012, 0]), (0.80, -0.35, -0.55), (0.45, -0.9, 0.15), 0.006, 0.105)
        H['klip'] = pecahkan(KI, b, awal, P_JEPIT, w_telapak=0, w_jari=(1, 1, 0.5, 0.1, 1.2), siku=SIKU_KI, w_letak=0.4, w_arah=0.6,
                             sasaran=[(0, 2, c + [0.007, 0, -0.012], 0.6, (-1, 0, 0)), (1, 2, c + [0.007, -0.004, 0.008], 0.5, None), (4, 2, c + [-0.007, -0.004, 0.0], 0.7, (1, 0, 0))], cerita=s.id + ' klip')
        return
    if s.id in PISTOL:
        y = lo[1]
        alas = saring(P, y=(y - 0.001, y + 0.02))
        c = np.array([0, y, alas[:, 2].mean()])
        m = jala_tangan(KA, H['pegang'])
        keluar = np.array([0, 0.060, -0.023])       # magasin masih 6 cm di luar gagang
        b = Benda(s.bag('Magasin') + [(s.jala['Badan'][0] + keluar, s.jala['Badan'][1]), (m[0] + keluar, m[1])], c + [0, 0.03, 0], 0.13)
        best = None
        for jr, tl in (((0.30, 0.20, -1.0), (1.0, 0.0, 0.30)), ((0.35, 0.50, -0.85), (0.95, 0.10, 0.40)), ((0.20, -0.10, -1.0), (1.0, 0.10, 0.2))):
            awal = genggam(c + np.array([-0.005, 0.022, 0.0]), jr, tl, 0.010, 0.080)
            h = pecahkan(KI, b, awal, P_MAG, w_telapak=0.7, siku=SIKU_KI, w_letak=0.5, w_arah=0.7, ulang=4, mirip=((1, 2), (2, 3)), cerita=s.id + ' mag')
            if best is None or h['biaya'] < best['biaya']:
                best = h
        H['mag'] = best
        b = Benda(s.bag('Magasin', 'Badan') + [m], c, 0.13)
        awal = genggam(c, (0.45, -0.10, -0.88), (0.20, 1.0, 0.10), 0.002, 0.052)
        H['dorong'] = pecahkan(KI, b, awal, P_DEPAN * 0.8, w_telapak=1.8, w_jari=(0.35, 0.35, 0.35, 0.35, 0.2), siku=SIKU_KI, w_letak=1.2, w_arah=3.0, mirip=((0, 1), (1, 2), (2, 3)), w_mirip=3.0, cerita=s.id + ' dorong')
        return
    b = Benda(s.bag('Magasin', 'Badan'), np.array([0, (lo[1] + hi[1]) / 2 - 0.01, (lo[2] + hi[2]) / 2]), 0.14)
    pj = -0.02 - lo[1]                    # panjang yang keluar dari badan
    y = max(lo[1] + 0.045, -0.02 - pj * 0.62) if pj > 0.11 else lo[1] + 0.030
    q = saring(P, y=(y - 0.012, y + 0.012))
    c = np.array([0, y, q[:, 2].mean()])
    best = None
    for jr, tl in (((0.30, 0.30, -1.0), (1.0, 0.0, 0.25)), ((0.45, 0.55, -0.8), (0.95, 0.10, 0.45)), ((0.15, 0.55, -0.9), (1.0, 0.1, 0.1))):
        awal = genggam(c + np.array([-0.006, 0, 0.004]), jr, tl, 0.012, 0.074)
        h = pecahkan(KI, b, awal, P_MAG, w_telapak=1.0, siku=SIKU_KI, w_letak=0.5, w_arah=0.8, ulang=4, cerita=s.id + ' mag', tol=0.0010)
        if best is None or h['biaya'] < best['biaya']:
            best = h
    H['mag'] = best


def kiri_tuas(s, H):
    if s.id in PISTOL:
        P = s.rapat['Baut']
        lo, hi = P.min(0), P.max(0)
        z = hi[2] - 0.026
        q = saring(P, z=(z - 0.012, z + 0.012))
        lb, at = q[:, 0].max(), q[:, 1].max()
        m = jala_tangan(KA, H['pegang'])
        # slide berada di belakang (terkunci) saat dipegang
        S = (s.jala['Baut'][0] + [0, 0, 0.042], s.jala['Baut'][1])
        z += 0.042
        b = Benda(s.bag('Badan') + [S, m], np.array([0, at, z]), 0.13)
        y = at - 0.014
        best = None
        for jr, tl in (((0.95, 0.22, -0.20), (0.22, -0.97, 0.0)), ((0.90, 0.40, -0.15), (0.42, -0.90, 0.0)), ((0.85, 0.10, -0.50), (0.15, -0.98, 0.1))):
            awal = genggam(np.array([0.0, at + 0.001, z + 0.004]), jr, tl, 0.003, 0.082)
            h = pecahkan(KI, b, awal, P_SLIDE, w_telapak=0.9, w_jari=(1, 1.1, 1.1, 0.7, 0.3), siku=SIKU_KI + [0, 0.05, 0], w_letak=0.45, w_arah=0.7, tol=0.0012, ulang=4, mirip=((0, 1), (1, 2), (2, 3)), w_mirip=2.0,
                         sasaran=[(0, 2, (lb, y, z - 0.024), 0.35, (-1, 0, 0)), (1, 2, (lb, y - 0.002, z - 0.004), 0.4, (-1, 0, 0)), (2, 2, (lb, y - 0.002, z + 0.014), 0.3, None)], cerita=s.id + ' slide')
            if best is None or h['biaya'] < best['biaya']:
                best = h
        h = best
        # simpan relatif terhadap slide di depan
        h['o'] = h['o'] - np.array([0, 0, 0.042])
        H['slide'] = h
        return
    if 'Tuas' in s.jala:
        P = s.rapat['Tuas']
        lo, hi = P.min(0), P.max(0)
        if s.id in ('mp5', 'ump45'):
            q = saring(P, x=(lo[0] - 1e-4, lo[0] + 0.014))
            a, z = q.min(0), q.max(0)
            c = (a + z) / 2
            d = np.array([c[0], c[1], a[2]])
            e = np.array([c[0], c[1], z[2]])
            cal = (((0.62, 0.45, -0.65), (0.55, -0.35, 0.75)), ((0.75, 0.20, -0.62), (0.55, -0.1, 0.85)))
        else:
            # gagang T di belakang: telunjuk dan tengah mengait sayap kiri dari depan, jempol dari belakang
            q = saring(P, z=(hi[2] - 0.016, hi[2] + 1e-4), x=(lo[0] - 1e-4, lo[0] + 0.012))
            a, z = q.min(0), q.max(0)
            c = (a + z) / 2 + np.array([0.002, 0, 0])
            d = np.array([c[0], c[1], a[2]])
            e = np.array([c[0], c[1], z[2]])
            cal = (((0.92, 0.15, -0.35), (0.35, -0.30, 0.9)), ((0.80, 0.40, -0.45), (0.45, -0.1, 0.9)), ((0.85, -0.25, -0.45), (0.40, -0.6, 0.7)))
        b = Benda(s.bag('Tuas', 'Badan', 'Baut'), c, 0.14)
        sas = [(0, 2, d + [0.002, 0.004, 0], 0.7, (0, 0, 1)), (1, 2, d + [0.004, -0.010, 0], 0.35, None), (4, 2, e + [-0.002, 0, 0], 0.7, (0, 0, -1))]
        pj = (0.7, 0.4, 0.0, 0.0, 0.8)
    else:
        # tuas di sisi kanan (keluarga AK, SS2, SVD): dikait dari depan
        P = s.rapat['Baut']
        hx = P[:, 0].max()
        q = saring(P, x=(hx - 0.013, hx + 1e-4))
        a, z = q.min(0), q.max(0)
        c = (a + z) / 2
        d = np.array([c[0], c[1], a[2]])
        e = np.array([c[0], c[1], z[2]])
        # tangan kiri lewat bawah, di belakang magasin; jempol mengait tuas dari depan, telunjuk menahan dari belakang
        b = Benda(s.bag('Baut', 'Badan', 'Magasin', 'Pelatuk'), c - [0.02, 0.03, 0], 0.15)
        cal = (((0.55, 0.80, -0.25), (-0.80, 0.55, 0.05)), ((0.40, 0.90, -0.10), (-0.90, 0.40, 0.10)), ((0.60, 0.75, 0.05), (-0.75, 0.60, 0.25)))
        sas = [(4, 2, d + [-0.002, 0, 0], 0.8, (0, 0, 1)), (0, 2, e + [-0.004, 0.004, 0], 0.4, None)]
        pj = (0.5, 0.4, 0.4, 0.4, 0.6)
    best = None
    for jr, tl in cal:
        awal = genggam(c + np.array([0, 0, -0.004]), jr, tl, 0.004, 0.110)
        h = pecahkan(KI, b, awal, P_KAIT, w_telapak=0, w_jari=pj, siku=SIKU_KI + [0, 0.05, 0], w_letak=0.35, w_arah=0.5, sasaran=sas, cerita=s.id + ' tuas')
        if best is None or h['biaya'] < best['biaya']:
            best = h
    H['tuas'] = best


def kanan_baut(s, H):
    """Bolt tangan: bola bolt dipegang jempol, telunjuk, dan jari tengah; tertutup lalu terangkat."""
    P, F = s.jala['Baut']
    o = s.pusat['Baut']
    for n, sudut in (('baut0', 0.0), ('baut1', 1.10)):
        c_, s_ = math.cos(sudut), math.sin(sudut)
        Q = (P - o) @ np.array([[c_, -s_, 0], [s_, c_, 0], [0, 0, 1]]).T + o
        r0 = P[:, 0].max()
        bola = Q[P[:, 0] > r0 - 0.016]
        c = (bola.min(0) + bola.max(0)) / 2
        rj = (bola[:, 2].max() - bola[:, 2].min()) / 2
        b = Benda([(Q, F)] + s.bag('Badan'), c, 0.14)
        if n == 'baut0':
            jr, tl = (-0.35, 0.30, -0.85), (-0.80, 0.35, 0.45)
            sas = [(0, 2, c + [0.002, 0.004, -rj], 0.6, (0, 0, 1)), (1, 2, c + [0.001, -0.007, -rj * 0.8], 0.4, None), (4, 2, c + [0.002, 0.003, rj], 0.6, (0, 0, -1))]
        else:
            jr, tl = (-0.55, 0.20, -0.80), (-0.70, 0.30, 0.60)
            sas = [(0, 2, c + [0.0, 0.004, -rj], 0.6, (0, 0, 1)), (1, 2, c + [0.0, -0.007, -rj * 0.8], 0.4, None), (4, 2, c + [0.0, 0.003, rj], 0.6, (0, 0, -1))]
        awal = genggam(c, jr, tl, 0.004, 0.105)
        h = pecahkan(KA, b, awal, P_JEPIT, w_telapak=0, w_jari=(0.8, 0.6, 0.2, 0, 0.8), siku=SIKU_KA, w_letak=0.35, w_arah=0.5, sasaran=sas, cerita=s.id + ' ' + n)
        h['o'] = h['o'] - c        # relatif terhadap pusat bola bolt pada pose itu
        H[n] = h
        H.setdefault('_bola', {})[n] = [round(float(v), 5) for v in c]


def granat(s, H):
    b = Benda(s.bag('Badan', 'Tuas'), np.array([0, 0.0, 0]), 0.13)
    lo, hi = s.kotak('Badan')
    c = np.array([0, -0.004 if s.id == 'granat' else 0.006, 0])
    best = None
    for jr, tl in (((-0.10, 0.30, -1.0), (-1.0, 0.0, 0.25)), ((0.10, 0.45, -0.9), (-1.0, 0.0, -0.1))):
        awal = genggam(c, jr, tl, 0.026, 0.074)
        h = pecahkan(KA, b, awal, P_BOLA, w_telapak=1.2, siku=np.array([0.16, -0.40, 0.34]), w_letak=0.6, cerita=s.id + ' bola')
        if best is None or h['biaya'] < best['biaya']:
            best = h
    H['bola'] = best
    P = s.rapat['Pin']
    # cincin: titik yang jauh dari sumbu granat
    q = P[P[:, 0] < P[:, 0].min() + 0.020] if abs(P[:, 0].min()) > abs(P[:, 0].max()) else P[P[:, 0] > P[:, 0].max() - 0.020]
    c = (q.min(0) + q.max(0)) / 2
    u, _, vt = np.linalg.svd(q - q.mean(0), full_matrices=False)
    nrm = vt[2] * np.sign(vt[2][2] if abs(vt[2][2]) > 0.3 else -vt[2][0])
    print('   cincin', s.id, c.round(3), 'normal', nrm.round(2), (q.max(0) - q.min(0)).round(3))
    b = Benda(s.bag('Pin') + [jala_tangan(KA, H['bola'])] + s.bag('Badan', 'Tuas'), c, 0.13)
    best = None
    for jr, tl in (((0.85, 0.30, -0.45), (0.35, -0.20, 0.9)), ((0.75, 0.55, -0.35), (0.55, -0.40, 0.7)), ((0.95, 0.0, -0.2), (0.2, -0.3, 0.95))):
        awal = genggam(c + np.array([-0.006, 0, 0]), jr, tl, 0.004, 0.112)
        h = pecahkan(KI, b, awal, P_KAIT, w_telapak=0, w_jari=(0.7, 0.2, 0, 0, 0.8), siku=np.array([-0.26, -0.34, 0.30]), w_letak=0.35, w_arah=0.5,
                     sasaran=[(0, 2, c + [-0.006, 0.0, -0.002], 0.6, None), (4, 2, c + [-0.006, -0.002, 0.002], 0.6, None)], cerita=s.id + ' pin')
        if best is None or h['biaya'] < best['biaya']:
            best = h
    H['pin'] = best


def satu(id, hanya):
    s, H = Senjata(id), {}
    if id in ('granat', 'kilat', 'asap'):
        granat(s, H)
        return id, H
    kerja = [('pegang', kanan_gagang), ('depan', kiri_depan), ('mag', kiri_mag), ('tuas', kiri_tuas)]
    if id in ('awm', 'kar98k'):
        kerja = kerja[:3] + [('baut', kanan_baut)]
    if id == 'm870':
        kerja = kerja[:3]
    for n, f in kerja:
        if hanya is None or n in hanya or (n == 'pegang' and id in PISTOL):
            f(s, H)
    return id, H


def tulis_gd(d):
    """Hasil akhir sebagai skrip supaya ikut terbawa ke dalam aplikasi."""
    b = ['class_name Genggaman', '## Dibuat oleh model/genggam_semua.py. Jangan diubah dengan tangan.', '## t = tiga kolom basis lalu letak pergelangan (ruang senjata); p = 21 sudut jari (derajat).', '', 'const D := {']
    for id in SEMUA:
        if id not in d:
            continue
        b.append('\t"%s": {' % id)
        for k, v in d[id].items():
            b.append('\t\t"%s": %s,' % (k, json.dumps(v, separators=(', ', ': '))))
        b.append('\t},')
    b.append('}')
    open(os.path.join(DI, '..', 'game', 'skrip', 'genggaman.gd'), 'w', encoding='utf-8', newline='\n').write('\n'.join(b) + '\n')


def _tugas(x):
    import contextlib, io
    b = io.StringIO()
    with contextlib.redirect_stdout(b):
        id, H = satu(*x)
    return id, H, b.getvalue()


if __name__ == '__main__':
    import multiprocessing as mp
    ids = SEMUA if len(sys.argv) < 2 or sys.argv[1] == 'semua' else sys.argv[1].split(',')
    hanya = sys.argv[2].split(',') if len(sys.argv) > 2 else None
    lama = json.load(open(KELUAR)) if os.path.exists(KELUAR) else {}
    t0 = time.time()
    with mp.Pool(min(4, len(ids))) as kolam:
        for id, H, cerita in kolam.imap_unordered(_tugas, [(i, hanya) for i in ids]):
            d = lama.setdefault(id, {})
            for k, h in H.items():
                d[k] = h if k == '_bola' else simpan(h)
            json.dump(lama, open(KELUAR, 'w'), separators=(',', ':'))
            tulis_gd(lama)
            print('==', id, round(time.time() - t0), 'dtk\n' + cerita, flush=True)

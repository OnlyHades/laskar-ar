# Keluarga AK: AK-47 (popor kayu), AK-74M (polimer), AKS-74U (pendek). mm, pelatuk y=0, laras z=0.
import math
from kit import *


def inti(k, kal='762', gagang='kayu', mag='baja'):
    k.aktif = 'Badan'
    # receiver pelat baja
    r = k.prof('receiver', tumpul([(-96, -34), (170, -34), (172, -28), (172, 12), (-94, 12), (-98, 4), (-98, -30)], [3, 3, 0, 0, 3, 3, 2]), 31, 'baja', 1.6, 2)
    # lekukan tekan di atas magasin
    for s in (1, -1):
        c = k.prof('c', tumpul([(66, -26), (104, -26), (104, -16), (66, -16)], 4.8), 3, 'baja', 0, x=s * 16.4, daftar=False)
        k.potong(r, c, bevel=0.6)
    # tutup receiver melengkung beralur
    n = 14
    pr = []
    for i in range(n + 1):
        a = math.pi * i / n
        pr.append((math.cos(a) * 15.2, 12 + math.sin(a) * 24.5))
    bm = bmesh.new()

    def busur(y, f=1.0, dz=0.0):
        return [bm.verts.new((p[0] * f, y, 11 + (p[1] - 11) * f + dz)) for p in pr]
    ys = [(-97, .30), (-95, .52), (-86, .78), (-76, .95), (-70, 1.0)]
    for i in range(7):
        y = -48 + i * 22
        ys += [(y, 1.0), (y + 1.6, 1.035), (y + 6, 1.035), (y + 7.6, 1.0)]
    ys += [(146, 1.0), (148, .97)]
    rg = [busur(y, f) for y, f in ys]
    for a, b in zip(rg, rg[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    bm.faces.new(rg[0])
    bm.faces.new(rg[-1])
    bot = [bm.edges.new((a[0], a[-1])) if False else None for a in rg]
    tp = k._obj('tutup', bm, 'baja', 0, 2, 35, 45)
    # lubang tuas kokang (kanan)
    k.prof('celah', tumpul([(40, 7), (146, 7), (146, 19), (40, 19)], 5), 2.4, 'gelap', 0.0, 1, x=14.6)
    k.pena('kancing_tutup', -93, 17, 4.4, 12, 'baja', 16)
    # paku keling
    for (y, z) in ((-84, -10), (-84, -26), (-60, -28), (130, -24), (150, -24), (160, -8), (160, 4), (52, -12), (116, -6)):
        for s in (1, -1):
            k.lathe('keling', [(0, 3.0), (1.0, 2.6), (1.6, 1.2)], 'baja', y, z, 14, 'x')
            o = k.kel['Badan'][-1]
            if s < 0:
                k.putar(o, 180, (0, y, z), 'Z')
            k.geser(o, (s * 15.4, 0, 0))
    # tuas pemilih
    k.pena('sumbu_pilih', -34, -8, 6.5, 37, 'baja')
    k.prof('pemilih', tumpul([(-42, -14), (-28, -16), (58, 14), (60, 20), (44, 19), (-36, -1), (-43, -4)], [5, 5, 2, 2, 3, 5, 4]), 2.4, 'baja', 0.7, 2, x=17.4)
    k.prof('pemilih_sirip', tumpul([(40, 13), (58, 17), (58, 21), (40, 19)], 1.2), 7, 'baja', 0.8, 2, x=20)
    for y in (4, -14):
        k.pena('pin', y, -14, 2.4, 33, 'baja', 14, 0.3)
    # pelindung pelatuk
    k.prof('pelindung', tumpul([(-22, -33), (-22, -62), (-14, -70), (34, -70), (40, -64), (40, -33), (36.5, -33), (36.5, -63), (33, -66.4), (-13, -66.4), (-18.5, -61), (-18.5, -33)],
                               [0, 9, 8, 6, 6, 0, 0, 5, 5, 6, 8, 0]), 12, 'baja', 0.8, 2)
    k.prof('penahan_mag', tumpul([(38, -34), (54, -34), (54, -58), (50, -72), (46, -72), (44, -58), (38, -56)], [0, 0, 3, 1.5, 1.5, 3, 2]), 13, 'baja', 1.2, 2)
    # gagang pistol
    k.gagang('gagang', [(-20, -33, -76, -35, 12.4, 3.0), (-23, -44, -76, -46, 13.0, 2.8), (-29, -60, -78, -62, 14.0, 2.5), (-34, -80, -82, -82, 14.6, 2.4),
                        (-41, -104, -88, -106, 15.0, 2.5), (-48, -126, -94, -127, 15.6, 2.7), (-51, -138, -94, -140, 15.0, 3.0)], gagang, 36, 1.4)
    # blok pisir
    k.prof('blok_pisir', tumpul([(148, 6), (216, 6), (216, 30), (210, 42), (168, 46), (150, 40)], [0, 0, 3, 4, 5, 4]), 25, 'baja', 1.4, 2)
    k.prof('daun_pisir', tumpul([(142, 44), (212, 41), (212, 45), (150, 50), (142, 50)], [1, 1, 1, 2, 1]), 12, 'baja', 0.7, 1)
    k.prof('takik', tumpul([(141, 43), (145, 43), (145, 55), (141, 55)], 0.6), 17, 'baja', 0.5, 1)
    c = k.kotak('c', 130, 160, 51.5, 60, 2.6, 'baja', 0, daftar=False)
    k.potong(k.kel['Badan'][-1], c)
    k.pena('geser_pisir', 176, 47, 4.4, 19, 'baja', 16)
    k.pena('tuas_gas', 208, 22, 5, 30, 'baja')
    k.lathe('laras', [(168, 9.4), (520, 7.6), (521, 7.2)], 'baja', 0, 0, 32)

    k.aktif = 'Pelatuk'
    k.prof('pelatuk', tumpul([(-3, -32), (6, -32), (5, -44), (7.5, -54), (13, -62), (10, -64.5), (3.5, -58), (-1, -46)], [0, 0, 4, 5, 1.4, 1.4, 6, 6]), 7.4, 'baja', 1.3, 2)

    k.aktif = 'Baut'
    k.lathe('pembawa', [(40, 9.5), (41, 11), (146, 11), (147, 10)], 'krom', 1.0, 13, 28)
    o = k.lathe('tuas_kokang', [(10, 5.4), (15, 5.0), (24, 3.6), (36, 3.8), (41, 5.0), (44, 4.6), (45, 2.6)], 'baja', 140, 13, 20, 'x')
    k.putar(o, 7, (10, 140, 13), 'Z')
    k.titik['Baut'] = (0, 100, 13)

    # magasin
    k.aktif = 'Magasin'
    if kal == '762':
        p0, s0, jari, pj, tb = (86, -20), 6, 232, 212, 60
    else:
        p0, s0, jari, pj, tb = (86, -20), 5, 420, 205, 60
    d, b = busur_mag(p0, s0, jari, pj, tb, 14)
    lebar = 25.5 if kal == '762' else 24
    k.prof('mag', d + b[::-1], lebar, mag, 2.4, 3)
    # rusuk mengikuti lengkung
    m1, m2 = busur_mag(p0, s0, jari, pj, 0.001, 14)
    for s in (1, -1):
        for off in ((-19, -6.5, 6.5, 19) if kal == '762' else (-17, 17)):
            pa, pb = [], []
            for i in range(3, 14):
                y, z = m1[i]
                a = math.radians(s0) + (pj / 14 * i) / jari
                nx, nz = math.cos(a), math.sin(a)
                pa.append((y + nx * (off + 2.4), z + nz * (off + 2.4)))
                pb.append((y + nx * (off - 2.4), z + nz * (off - 2.4)))
            k.prof('rusuk', pa + pb[::-1], 2.4, mag, 0.9, 2, x=s * (lebar / 2 + 0.1))
    ud, ub = Vector(d[-1]), Vector(b[-1])
    ar = (Vector(d[-1]) - Vector(d[-2])).normalized()
    sm = (ud - ub).normalized()
    k.prof('alas', tumpul([tuple(ud - ar * 3 + sm * 3), tuple(ud + ar * 4 + sm * 3), tuple(ub + ar * 4 - sm * 3), tuple(ub - ar * 3 - sm * 3)], 1.2), lebar + 4, mag, 1.0, 2)
    k.lathe('peluru', [(66, 5.6), (67, 5.7), (98, 5.2), (102, 4.2), (106, 4.1)], 'kuningan' if kal != '762' else 'baja', 5, -13, 18)
    k.lathe('proyektil', [(106, 3.9), (112, 3.4), (119, 1.8), (122, 0.5)], 'tembaga', 5, -13, 18)
    k.titik['Magasin'] = (0, 62, -40)
    k.titik['Pelatuk'] = (0, 2, -30)
    k.titik['Keluar'] = (17, 108, 16)
    k.titik['TanganKa'] = (0, -52, -78)


def popor_kayu(k, mat='kayu'):
    k.aktif = 'Badan'
    s = [(-94, -36, -94, 5, 14.5, 2.8), (-104, -40, -104, 3, 15.5, 2.6), (-128, -46, -128, -3, 16.5, 2.4), (-152, -53, -152, -7, 17.6, 2.4), (-172, -58, -172, -2, 18.8, 2.5),
         (-190, -63, -188, 2, 19.6, 2.6), (-250, -78, -250, 2, 20.4, 2.7), (-318, -95, -318, 1, 20.8, 2.9)]
    k.gagang('popor', s, mat, 44, 1.2)
    k.prof('pelat_popor', tumpul([(-317, 2), (-323, 0), (-324, -92), (-317, -97)], 2), 41.6, 'baja', 1.6, 2)
    k.sekrup('sk1', -108, -10, 4.2, 1, 15.2)
    k.sekrup('sk2', -108, -28, 4.2, 1, 15.2)
    k.pena('gesper', -290, -92, 4, 14, 'baja')


def popor_polimer(k):
    k.aktif = 'Badan'
    s = [(-94, -34, -94, 6, 14.5, 3.0), (-112, -38, -112, 5, 15.5, 2.9), (-140, -46, -140, 2, 16.5, 2.8), (-200, -64, -200, 1, 18.6, 3.0), (-316, -95, -316, 0, 20, 3.4)]
    o = k.gagang('popor', s, 'polimer', 40, 1.2)
    for sd in (1, -1):
        c = k.prof('c', tumpul([(-150, -12), (-292, -14), (-292, -72), (-200, -50), (-150, -36)], 8), 5, 'polimer', 0, x=sd * 20.4, daftar=False)
        k.potong(o, c)
    k.prof('pelat_popor', tumpul([(-314, 2), (-323, 0), (-325, -92), (-314, -98)], 3), 41, 'karet', 2.0, 2)
    k.lathe('engsel', [(-40, 6), (-39, 7), (6, 7), (7, 6)], 'baja', -15, -98, 20, 'z')


def popor_rangka(k):
    """Popor segitiga besi AKS-74U."""
    k.aktif = 'Badan'
    k.prof('blok_belakang', tumpul([(-112, -32), (-94, -32), (-94, 12), (-108, 12), (-114, 2)], [4, 0, 0, 5, 4]), 30, 'baja', 1.6, 2)
    o = k.prof('popor', tumpul([(-108, 4), (-300, 2), (-306, -4), (-314, -88), (-306, -92), (-296, -84), (-110, -26)], [3, 5, 6, 5, 6, 8, 3]), 11, 'baja', 2.2, 2)
    c = k.prof('c', tumpul([(-122, -5), (-294, -7), (-302, -74), (-288, -74), (-122, -21)], [4, 5, 6, 8, 3]), 40, 'baja', 0, daftar=False)
    k.potong(o, c, bevel=1.4, seg=2)
    k.prof('bantal', tumpul([(-300, 6), (-310, 4), (-319, -90), (-309, -96)], 3), 24, 'karet', 2.2, 2)


def depan_kayu(k, mat='kayu', bawah_y=(171, 331)):
    k.aktif = 'Badan'
    a, b = bawah_y
    k.lathe('dudukan', [(a - 1, 14), (a + 4, 14)], 'baja', 0, 0, 24)
    # bagian bawah: gemuk di tengah
    s = []
    for (y, zb, zt, hw, e) in ((a, -26, 8, 15.5, 3.0), (a + 8, -32, 12, 19, 2.6), (a + 24, -33, 14, 21.5, 2.5), (a + 60, -31, 14, 22, 2.5), (a + 110, -28, 14, 20.5, 2.5), (b - 6, -25, 13, 18.5, 2.6), (b, -23, 11, 17.0, 2.8)):
        s.append(((0, y, (zb + zt) / 2), (1, 0, 0), (0, 0, 1), hw, (zt - zb) / 2, e))
    o = k.loft('pelindung_bawah', s, mat, 40, 1.0)
    for sd in (1, -1):
        c = k.loft('c', [((sd * 23.5, y, -8), (1, 0, 0), (0, 0, 1), 2.8 * f, 7.5 * f, 2.2) for y, f in ((a + 40, .3), (a + 52, 1), (b - 36, 1), (b - 24, .3))], mat, 18, 0, daftar=False)
        k.potong(o, c)
    # atas (di atas pipa gas)
    s = []
    for (y, hw, zt) in ((218, 13, 38), (224, 15.4, 41.5), (300, 15.0, 41), (326, 14, 39.5), (331, 12.6, 38)):
        s.append(((0, y, (13 + zt) / 2), (1, 0, 0), (0, 0, 1), hw, (zt - 13) / 2, 2.6))
    k.loft('pelindung_atas', s, mat, 36, 0.8)
    k.prof('gelang', tumpul([(330, -26), (340, -24), (340, 12), (330, 12)], 2), 32, 'baja', 1.6, 2)


def gas_depan(k, y_blok=418, y_pejera=512, tinggi=50, mulut='miring'):
    k.aktif = 'Badan'
    k.tabung('pipa_gas', 214, y_blok - 4, 9.4, 'baja', 0, 27, 24, 0.6)
    k.prof('blok_gas', tumpul([(y_blok - 46, 18), (y_blok - 10, 18), (y_blok - 2, 10), (y_blok + 14, 10), (y_blok + 14, -10), (y_blok - 14, -10), (y_blok - 14, 6), (y_blok - 22, 14)], 3), 17, 'baja', 1.6, 2)
    k.lathe('kepala_gas', [(y_blok - 48, 10), (y_blok - 46, 11.4), (y_blok - 8, 11.4), (y_blok - 5, 9)], 'baja', 0, 27, 24)
    k.lathe('gelang_gas', [(y_blok - 16, 10.6), (y_blok - 14, 11.8), (y_blok + 13, 11.8), (y_blok + 15, 10.6)], 'baja', 0, 0, 28)
    k.tabung('batang_bersih', y_blok - 80, y_pejera + 8, 2.6, 'baja', 0, -15.5, 12, 0.4)
    y = y_pejera
    k.lathe('gelang_pejera', [(y - 16, 10.4), (y - 14, 11.8), (y + 14, 11.8), (y + 16, 10.4)], 'baja', 0, 0, 28)
    k.prof('tiang_pejera', tumpul([(y - 16, 4), (y + 12, 4), (y + 8, 30), (y - 10, 30)], [0, 0, 4, 4]), 11, 'baja', 1.4, 2)
    k.lathe('cincin_pejera', [(y - 9, 7.6), (y - 8, 9.4), (y + 6, 9.4), (y + 7, 7.6)], 'baja', 0, 32, 24)
    for s in (1, -1):
        o = k.prof('telinga', tumpul([(y - 9, 32), (y + 7, 32), (y + 6, tinggi + 5), (y - 6, tinggi + 7)], [1, 1, 6, 6]), 2.6, 'baja', 0.8, 2, x=s * 8.2)
        k.putar(o, s * -8, (s * 8, y, 32), 'Y')
    k.lathe('pejera', [(32, 2.0), (tinggi - 1, 1.4), (tinggi, 1.0)], 'baja', 0, y - 1, 12, 'z')
    k.prof('kaki_pejera', tumpul([(y - 8, -4), (y + 6, -4), (y + 6, -18), (y - 8, -18)], 2), 8, 'baja', 1, 2)
    if mulut == 'miring':
        o = k.lathe('rem', [(y + 16, 9.4), (y + 17, 10.6), (y + 44, 10.6), (y + 44, 5.4), (y + 16, 5.4), (y + 16, 9.4)], 'baja', 0, 0, 32, tutup=False)
        c = k.prof('c', [(y + 26, 14), (y + 60, 14), (y + 60, -14), (y + 42, -14)], 40, 'baja', 0, daftar=False)
        k.potong(o, c, bevel=0.5)
        k.titik['Moncong'] = (0, y + 44, 0)
    elif mulut == '74':
        o = k.lathe('rem', [(y + 16, 9), (y + 17, 12.4), (y + 42, 12.4), (y + 44, 11), (y + 48, 11), (y + 50, 12.6), (y + 80, 12.6), (y + 82, 11.4), (y + 82, 5), (y + 16, 5), (y + 16, 9)], 'baja', 0, 0, 32, tutup=False)
        al = [k.kotak('c', y + 62, y + 72, -7.5, 7.5, 40, 'baja', 0, daftar=False)]
        for dx in (-5, 5):
            al.append(k.lathe('c', [(6, 1.7), (20, 1.7)], 'baja', dx, y + 53, 10, 'z', daftar=False))
        k.potong(o, *al, bevel=0.5)
        k.titik['Moncong'] = (0, y + 83, 0)
    else:
        k.lathe('corong', [(y + 10, 10), (y + 12, 14), (y + 56, 14), (y + 60, 12), (y + 82, 17.5), (y + 82, 15.5), (y + 60, 9), (y + 10, 9), (y + 10, 10)], 'baja', 0, 0, 36, tutup=False)
        k.titik['Moncong'] = (0, y + 83, 0)
    k.titik['Bidik'] = (0, 110, tinggi)


def ak47():
    k = Kit('ak47')
    inti(k, '762', 'kayu')
    popor_kayu(k)
    depan_kayu(k)
    gas_depan(k, tinggi=51.5)
    k.tulisan += [('3', 150, 34, 4, 1), ('LK 27 0426', 134, 0, 4.2, -1)]
    k.titik['Bidik'] = (0, 100, 53.6)
    k.titik['TanganKi'] = (0, 250, -33)
    return k


def ak74m():
    k = Kit('ak74m')
    inti(k, '545', 'polimer', 'polimer')
    popor_polimer(k)
    depan_kayu(k, 'polimer')
    gas_depan(k, tinggi=51.5, mulut='74')
    k.tulisan += [('LK 74 1998', 134, 0, 4.2, -1)]
    k.titik['Bidik'] = (0, 100, 53.6)
    k.titik['TanganKi'] = (0, 250, -33)
    return k


def aks74u():
    k = Kit('aks74u')
    inti(k, '545', 'polimer', 'bakelit')
    popor_rangka(k)
    k.aktif = 'Badan'
    s = []
    for (y, zb, zt, hw) in ((171, -26, 8, 15.5), (180, -30, 12, 19), (230, -28, 13, 20), (262, -24, 12, 18), (266, -22, 10, 16)):
        s.append(((0, y, (zb + zt) / 2), (1, 0, 0), (0, 0, 1), hw, (zt - zb) / 2, 2.6))
    k.loft('pelindung_bawah', s, 'kayu', 40, 1.0)
    s = [((0, y, 26), (1, 0, 0), (0, 0, 1), hw, 14, 2.6) for y, hw in ((214, 13), (220, 15.5), (258, 15), (264, 13))]
    k.loft('pelindung_atas', s, 'kayu', 36, 0.8)
    # potong laras panjang bawaan
    for o in [o for o in k.kel['Badan'] if o.name.startswith('laras')]:
        k.kel['Badan'].remove(o)
        bpy.data.objects.remove(o, do_unlink=True)
    k.lathe('laras', [(168, 9.4), (300, 8), (301, 7.4)], 'baja', 0, 0, 32)
    k.tabung('pipa_gas', 214, 272, 9.4, 'baja', 0, 27, 24)
    y = 284
    k.prof('blok', tumpul([(y - 18, -11), (y + 14, -11), (y + 14, 12), (y + 4, 34), (y - 18, 36)], [3, 3, 5, 5, 3]), 20, 'baja', 1.8, 2)
    for sd in (1, -1):
        o = k.prof('telinga', tumpul([(y - 10, 32), (y + 4, 32), (y + 3, 56), (y - 7, 57)], [1, 1, 6, 6]), 2.6, 'baja', 0.8, 2, x=sd * 8.4)
    k.lathe('pejera', [(32, 2.0), (50.5, 1.4), (51.5, 1.0)], 'baja', 0, y - 3, 12, 'z')
    k.lathe('corong', [(y + 14, 11), (y + 16, 15), (y + 62, 15), (y + 66, 12.6), (y + 90, 18.4), (y + 90, 16.4), (y + 66, 9), (y + 14, 9), (y + 14, 11)], 'baja', 0, 0, 40, tutup=False)
    k.titik['Moncong'] = (0, y + 91, 0)
    k.titik['Bidik'] = (0, 100, 53.6)
    k.titik['TanganKi'] = (0, 222, -30)
    return k

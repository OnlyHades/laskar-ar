# M870, SS2-V1, granat, drone peluru kosong. mm, pelatuk y=0, laras z=0.
import math
from kit import *
import senjata_ar as ar


def m870():
    k = Kit('m870')
    k.aktif = 'Badan'
    r = k.prof('receiver', tumpul([(-36, -30), (-28, -49), (150, -49), (157, -46), (157, 12), (150, 15), (70, 15), (6, 13), (-30, -2)], [6, 6, 3, 3, 3, 4, 20, 20, 8]), 33, 'baja', 7, 4, sudut=30)
    c = k.prof('c', tumpul([(70, -11), (142, -11), (142, 9), (70, 9)], 5), 20, 'baja', 0, x=16, daftar=False)
    k.potong(r, c, bevel=0.8)
    c = k.prof('c', [(28, -60), (120, -60), (120, -42), (28, -42)], 23, 'baja', 0, daftar=False)
    k.potong(r, c, bevel=0.6)
    k.rel('rel', 0, 150, 14.4, 'baja')
    k.pena('pin1', -14, -36, 3.6, 34, 'baja', 16)
    k.pena('pin2', 44, -40, 3.6, 34, 'baja', 16)
    # popor sintetis klasik
    s = [(-34, -46, -34, -3, 15.6, 2.7), (-50, -49, -50, -8, 16.6, 2.6), (-80, -56, -80, -16, 17, 2.4), (-106, -66, -106, -21, 17.4, 2.35), (-126, -78, -126, -24, 17.8, 2.4), (-144, -84, -140, -24, 18.2, 2.5), (-166, -84, -160, -20, 18.8, 2.6),
         (-220, -92, -214, -22, 20, 2.7), (-300, -108, -296, -27, 20.8, 2.9), (-338, -116, -334, -29, 21, 3.1)]
    k.gagang('popor', s, 'polimer', 44, 0.8)
    k.prof('bantalan', tumpul([(-334, -28), (-352, -32), (-358, -60), (-356, -116), (-337, -119)], [2, 6, 10, 6, 2]), 42, 'karet', 4, 3)
    for sd in (1, -1):
        o = k.prof('cengkeram', tumpul([(-72, -28), (-122, -36), (-134, -72), (-96, -58)], 7), 2.0, 'karet', 0.8, 2, x=sd * 17.0)
    # laras dan tabung
    k.lathe('laras', [(150, 14), (190, 13.4), (240, 12), (610, 11), (612, 11.4), (624, 11.4), (625, 10.6), (625, 9.2), (610, 9.0)], 'baja', 0, 0, 40, tutup=False)
    k.lathe('tabung', [(152, 12.6), (560, 12.6), (561, 14.4), (584, 14.4), (587, 12)], 'baja', 0, -31, 32)
    k.prof('klem', tumpul([(538, -46), (556, -46), (556, 13), (538, 13)], 5), 22, 'baja', 4, 2)
    k.lathe('pejera_alas', [(594, 11), (596, 12.6), (618, 12.6), (620, 11)], 'baja', 0, 0, 28)
    k.prof('pejera', tumpul([(596, 11), (620, 11), (612, 23), (606, 27)], [1, 1, 3, 2]), 5, 'baja', 1, 2)
    k.lathe('titik_putih', [(0, 1.8), (1, 1.6)], 'putih', 0, 23.5, 12)
    k.geser(k.kel['Badan'][-1], (0, 605.8, 0))
    # pisir hantu di rel
    k.prof('pisir_alas', tumpul([(4, 21), (28, 21), (26, 28), (6, 28)], 1.6), 22, 'baja', 1.4, 2)
    o = k.lathe('pisir', [(12, 4.2), (12, 7.4), (18, 7.4), (18, 4.2), (12, 4.2)], 'baja', 0, 31, 24, tutup=False)
    for sd in (1, -1):
        k.prof('sayap', tumpul([(6, 24), (26, 24), (22, 40), (10, 40)], [1, 1, 4, 4]), 2.6, 'baja', 0.9, 2, x=sd * 11)
    # tempat peluru samping
    k.prof('pelat_samping', tumpul([(14, -40), (146, -40), (146, 8), (14, 8)], 3), 3, 'polimer', 1, 2, x=-18.5)
    for i in range(5):
        y = 32 + i * 24
        k.lathe('p%d' % i, [(-34, 10.4), (-32, 10.4), (-31.5, 9.9), (26, 9.9), (27, 8.6)], 'merah', -30, y, 22, 'z')
        k.lathe('pk%d' % i, [(-36, 11), (-34.6, 11.2), (-34, 10.4), (-20, 10.35)], 'kuningan', -30, y, 22, 'z')
    k.prof('ikat', tumpul([(18, -22), (142, -22), (142, -8), (18, -8)], 1), 24, 'kain', 3, 2, x=-30)
    # pelindung pelatuk
    k.prof('rumah_pelatuk', tumpul([(-34, -46), (110, -46), (110, -54), (60, -56), (54, -62), (46, -78), (30, -84), (-6, -84), (-24, -76), (-34, -60)], [0, 0, 3, 5, 5, 9, 10, 10, 10, 6]), 13, 'baja', 2, 2)
    c = k.prof('c', tumpul([(-24, -56), (46, -56), (40, -74), (28, -79), (-5, -79), (-20, -72)], [5, 5, 8, 8, 8, 8]), 40, 'baja', 0, daftar=False)
    k.potong(k.kel['Badan'][-1], c, bevel=0.9, seg=2)
    k.titik['Moncong'] = (0, 626, 0)
    k.titik['Keluar'] = (17, 106, -1)
    k.titik['Bidik'] = (0, -20, 31)
    k.titik['TanganKa'] = (0, -90, -52)
    k.aktif = 'Pelatuk'
    k.prof('pelatuk', tumpul([(2, -54), (12, -54), (10.5, -64), (12, -71), (16, -76.5), (13, -78), (7, -72), (3, -64)], [0, 0, 4, 4, 1.2, 1.2, 5, 5]), 7, 'baja', 1.2, 2)
    k.titik['Pelatuk'] = (0, 7, -52)
    k.aktif = 'Baut'
    k.lathe('baut', [(66, 9), (68, 12), (146, 12), (148, 10)], 'krom', 1.5, -1, 28)
    k.titik['Baut'] = (0, 104, 0)
    # pompa
    k.aktif = 'Pompa'
    pr = [(256, 17), (258, 20)]
    s = []
    for i in range(20):
        y = 266 + i * 7.4
        pr += [(y, 20.6), (y + 1.2, 18.9), (y + 2.6, 18.9), (y + 3.8, 20.6)]
    pr += [(416, 20.4), (420, 18)]
    o = k.lathe('pompa', pr, 'polimer', 0, -31, 40, halus=30)
    k.prof('pompa_atas', tumpul([(262, -30), (416, -30), (414, -10), (266, -10)], [0, 0, 5, 5]), 38, 'polimer', 5, 3)
    for sd in (1, -1):
        k.prof('batang', [(150, -26), (262, -26), (262, -18), (150, -18)], 2.4, 'baja', 0.4, 1, x=sd * 13.5)
    k.titik['Pompa'] = (0, 330, -31)
    k.titik['TanganKi'] = (0, 336, -52)
    # satu peluru untuk animasi isi ulang
    k.aktif = 'Magasin'
    k.lathe('pel', [(0, 11), (1.4, 11.2), (2, 10.4), (16, 10.35)], 'kuningan', 0, 0, 24)
    k.lathe('pel2', [(16, 10), (58, 10), (60, 8.6)], 'merah', 0, 0, 24)
    k.titik['Magasin'] = (0, 0, 0)
    k.tulisan += [('MODEL 870', 20, -34, 4.4, 1), ('12 GAUGE', 20, -40, 3.8, 1), ('LK 0426', 100, -30, 4.2, 1)]
    return k


def ss2v1():
    k = Kit('ss2v1')
    k.aktif = 'Badan'
    a = k.prof('atas', tumpul([(-98, -22), (145, -22), (145, 30), (138, 36), (-88, 36), (-98, 26)], [0, 0, 2, 4, 6, 6]), 34, 'baja', 5, 3, sudut=30)
    c = k.kotak('c', 34, 92, -8, 12, 16, 'baja', 2, x=17, daftar=False)
    k.potong(a, c, bevel=0.6)
    k.rel('rel', -70, 128, 35.4, 'baja')
    k.prof('tutup_lubang', tumpul([(34, 14), (92, 14), (92, 20), (34, 20)], 1.5), 4, 'baja', 1, 2, x=17.6)
    k.prof('tonjol', tumpul([(74, -4), (104, -4), (104, 10), (74, 10)], 2), 3, 'baja', 1, 2, x=-17.4)
    # receiver bawah
    b = k.prof('bawah', tumpul([(-98, -21), (124, -21), (124, -72), (118, -76), (46, -72), (42, -62), (38, -52), (-20, -50), (-60, -52), (-92, -40)], [2, 0, 4, 4, 3, 5, 5, 6, 12, 10]), 28, 'baja', 2.4, 2)
    c = k.prof('c', [(51, -90), (115, -90), (115, -26), (51, -26)], 23.4, 'baja', 0, daftar=False)
    k.potong(b, c, bevel=0.6)
    k.prof('tombol', tumpul([(34, -36), (50, -36), (50, -26), (34, -26)], 2), 31, 'baja', 1.2, 2)
    k.lathe('pilih', [(14, 7), (15, 7.6), (18, 7.6), (19, 6.6)], 'baja', -20, -34, 22, 'x')
    o = k.kel['Badan'][-1]
    k.putar(o, 180, (0, -20, -34), 'Z')
    k.prof('pilih_t', tumpul([(-24, -30), (8, -26), (8, -30), (-24, -38)], [3, 1.6, 1.6, 3]), 3.4, 'baja', 1, 2, x=-17.4)
    for y, z in ((-80, -30), (112, -34)):
        k.pena('pin', y, z, 4.4, 30, 'baja', 18)
    k.prof('pelindung', tumpul([(-26, -48), (-20, -70), (-8, -80), (32, -80), (44, -70), (46, -60), (42, -60), (40, -68), (31, -75.5), (-6, -75.5), (-16, -67.5), (-21.5, -48)], [0, 6, 7, 7, 6, 0, 0, 5, 6, 6, 6, 0]), 10, 'baja', 1, 2)
    o = k.gagang('gagang', [(-13, -48, -66, -46, 14, 3.0), (-22, -64, -74, -58, 14.6, 2.7), (-36, -90, -86, -80, 15.2, 2.6), (-52, -120, -100, -108, 15.8, 2.7), (-66, -152, -112, -138, 16.6, 2.9)], 'polimer', 36, 1.4)
    for i in range(9):
        t = i / 8
        y, z = -34 - t * 44, -66 - t * 60
        for sd in (1, -1):
            k.prof('rusuk', tumpul([(y + 1, z + 3), (y - 31, z + 9.4), (y - 31, z + 12.4), (y + 1, z + 6)], 1.4), 2, 'polimer', 0.8, 2, x=sd * (13.9 + t * 1.6))
    # pelindung laras: bawah bergerigi, atas berlubang
    pr = [(145, 24), (148, 28)]
    for i in range(20):
        y = 154 + i * 10.6
        pr += [(y, 29), (y + 6, 29), (y + 7.4, 26.6), (y + 9.2, 26.6)]
    pr += [(368, 29), (374, 26)]
    h = k.lathe('pelindung', pr, 'polimer', 0, 2, 44, halus=30)
    c = k.kotak('c', 100, 400, 6, 60, 90, 'polimer', 0, daftar=False)
    k.potong(h, c)
    s = [((0, y, 6), (1, 0, 0), (0, 0, 1), hw, 26, 2.3) for y, hw in ((145, 25), (149, 27.5), (368, 27), (374, 24))]
    at = k.loft('pelindung_atas', s, 'polimer', 44, 0)
    c = k.kotak('c', 100, 400, -60, 5.8, 90, 'polimer', 0, daftar=False)
    k.potong(at, c)
    al = [k.prof('c', tumpul([(162 + i * 25, 18), (180 + i * 25, 18), (180 + i * 25, 23), (162 + i * 25, 23)], 2.4), 90, 'polimer', 0, daftar=False) for i in range(8)]
    k.potong(at, *al, bevel=0.6)
    k.lathe('dalam', [(150, 18), (370, 18)], 'gelap', 0, 4, 20)
    # laras, pipa gas, pejera tinggi
    k.lathe('laras', [(140, 10), (440, 8.8), (580, 8.4)], 'baja', 0, 0, 32)
    k.tabung('pipa_gas', 366, 430, 8.6, 'baja', 0, 26, 24)
    k.lathe('pengatur', [(382, 10), (384, 11.6), (404, 11.6), (406, 10)], 'baja', 0, 26, 24)
    y = 436
    f = k.prof('pejera_kaki', tumpul([(y - 28, -12), (y + 20, -12), (y + 20, 10), (y + 10, 30), (y + 6, 76), (y - 8, 82), (y - 12, 72), (y - 26, 32)], [3, 3, 4, 10, 6, 5, 5, 6]), 16, 'baja', 2, 2)
    c = k.prof('c', tumpul([(y - 16, 34), (y + 2, 34), (y - 1, 62), (y - 8, 62)], 4), 40, 'baja', 0, daftar=False)
    k.potong(f, c, bevel=1)
    for sd in (1, -1):
        k.prof('telinga', tumpul([(y - 12, 66), (y + 6, 66), (y + 3, 86), (y - 8, 88)], [1, 1, 6, 6]), 2.6, 'baja', 0.8, 2, x=sd * 8.6)
    k.lathe('pejera', [(66, 1.8), (80, 1.3), (81, 1.0)], 'baja', 0, y - 2, 12, 'z')
    k.lathe('gelang_tali', [(-7, 6), (-7, 8), (7, 8), (7, 6), (-7, 6)], 'krom', 446, -18, 20, 'x', tutup=False)
    o = k.lathe('penyembur', [(572, 9.6), (574, 11), (586, 11), (588, 10), (590, 11), (646, 11), (650, 9.6), (650, 6.2), (572, 6.2), (572, 9.6)], 'baja', 0, 0, 36, tutup=False)
    al = []
    for a in (0, 60, 120, 180, 240, 300):
        c = k.kotak('c', 612, 638, 0, 20, 3.6, 'baja', 0, daftar=False)
        k.putar(c, a, (0, 0, 0), 'Y')
        al.append(c)
    k.potong(o, *al, bevel=0.4)
    # gagang jinjing
    j = k.prof('jinjing', tumpul([(-72, 42), (122, 42), (118, 58), (104, 70), (60, 80), (-24, 82), (-72, 82)], [2, 2, 5, 10, 16, 10, 4]), 15, 'baja', 2.6, 3)
    c = k.prof('c', tumpul([(-10, 52), (100, 52), (92, 62), (56, 70), (-10, 71)], [7, 5, 6, 10, 7]), 50, 'baja', 0, daftar=False)
    k.potong(j, c, bevel=1.6, seg=2)
    k.prof('jinjing_alas', tumpul([(-72, 40), (122, 40), (122, 49), (-72, 49)], 1.5), 26, 'baja', 1.4, 2)
    for y2 in (-52, 100):
        k.pena('jepit', y2, 45, 7, 36, 'baja', 20)
    k.prof('pisir_alas', tumpul([(-72, 76), (-40, 76), (-40, 84), (-72, 84)], 2), 26, 'baja', 1.4, 2)
    for sd in (1, -1):
        k.prof('pisir_sayap', tumpul([(-72, 66), (-42, 66), (-46, 92), (-68, 92)], [1, 1, 7, 7]), 3, 'baja', 1, 2, x=sd * 12)
    o = k.prof('pisir', tumpul([(-58, 80), (-54, 80), (-54, 91), (-58, 91)], 1), 11, 'baja', 0.8, 2)
    c = k.lathe('c', [(-70, 2.0), (-40, 2.0)], 'baja', 0, 86, 16, daftar=False)
    k.potong(o, c)
    k.lathe('drum', [(13, 9), (14, 10), (20, 10), (21, 9)], 'baja', -57, 60, 24, 'x')
    # popor lipat
    k.prof('engsel', tumpul([(-136, -30), (-96, -30), (-96, 30), (-126, 30), (-136, 10)], [4, 0, 0, 5, 6]), 28, 'baja', 2.4, 2)
    k.lathe('batang_atas', [(-316, 10), (-314, 11), (-134, 11), (-132, 10)], 'polimer', 0, 6, 24)
    bt = k.lathe('batang_bawah', [(0, 7.4), (2, 8), (144, 8), (146, 7.4)], 'baja', 0, 0, 20)
    k.putar(bt, 35, (0, 0, 0), 'X')
    k.geser(bt, (0, -320, -76))
    k.prof('siku', tumpul([(-262, -2), (-236, -2), (-204, 2), (-214, 10), (-262, 10)], 3), 12, 'polimer', 2, 2)
    k.prof('bantalan', tumpul([(-312, 22), (-328, 26), (-342, 14), (-340, -88), (-326, -98), (-314, -84)], [5, 8, 8, 8, 8, 6]), 30, 'karet', 5, 3)
    # bagian gerak
    k.aktif = 'Pelatuk'
    k.prof('pelatuk', tumpul([(-2, -48), (6, -48), (5, -58), (6.6, -66), (11, -72.5), (8, -74.5), (2, -69), (-1, -59)], [0, 0, 4, 4, 1.2, 1.2, 5, 5]), 7, 'baja', 1.2, 2)
    k.titik['Pelatuk'] = (0, 2, -46)
    k.aktif = 'Baut'
    k.lathe('pembawa', [(26, 10), (28, 12.6), (94, 12.6), (96, 11)], 'krom', 0, 2, 28)
    k.lathe('tuas', [(12, 5), (18, 4.6), (30, 4.4), (42, 5.6), (46, 5.0), (47, 3)], 'baja', 98, 6, 20, 'x')
    k.titik['Baut'] = (0, 60, 4)
    k.aktif = 'Magasin'
    d, b_ = busur_mag((83, -30), 0, 0, 56, 60, 2)
    d2, b2 = busur_mag((83, -86), 2, 430, 104, 60, 8)
    k.prof('mag', d + d2[1:] + (b_ + b2[1:])[::-1], 22, 'alu_mag', 2.6, 3)
    for s_ in (1, -1):
        for off in (-13, 13):
            dd, bb = busur_mag((83 + off, -92), 2, 430, 86, 6, 8)
            k.prof('rusuk', dd + bb[::-1], 1.8, 'alu_mag', 0.8, 2, x=s_ * 11.2)
    ud, ub = Vector(d2[-1]), Vector(b2[-1])
    ar_ = (Vector(d2[-1]) - Vector(d2[-2])).normalized()
    sm = (ud - ub).normalized()
    k.prof('alas', tumpul([tuple(ud - ar_ * 2 + sm * 2.4), tuple(ud + ar_ * 3.4 + sm * 2.4), tuple(ub + ar_ * 3.4 - sm * 2.4), tuple(ub - ar_ * 2 - sm * 2.4)], 1.2), 25.4, 'baja', 1, 2)
    k.lathe('peluru', [(58, 4.8), (59, 4.9), (98, 4.6), (103, 3.2), (108, 3.1)], 'kuningan', 4.5, -23, 18)
    k.titik['Magasin'] = (0, 83, -60)
    k.titik['Keluar'] = (18, 62, 2)
    k.titik['Moncong'] = (0, 651, 0)
    k.titik['Bidik'] = (0, -72, 86)
    k.titik['TanganKi'] = (0, 256, -27)
    k.titik['TanganKa'] = (0, -54, -88)
    k.tulisan += [('SS2-V1  KAL 5.56', 8, 22, 5, -1), ('BUATAN INDONESIA', 8, 14, 4, -1), ('LK 000426', 8, 6, 5, -1)]
    return k


def _sumbu(k, z, mat_tuas='hijau', turun=70, r=8):
    """Kepala sumbu granat dengan tuas pengaman dan cincin."""
    k.aktif = 'Badan'
    k.lathe('leher', [(z, r + 2), (z + 3, r + 2), (z + 4, r), (z + 12, r)], 'kuningan', 0, 0, 24, 'z')
    k.prof('kepala', tumpul([(-12, z + 10), (13, z + 10), (13, z + 30), (-6, z + 32), (-15, z + 25)], [2, 1, 3, 4, 4]), 15, mat_tuas, 1.8, 2)
    k.pena('engsel', -10, z + 25, 3, 18, 'baja', 14)
    k.aktif = 'Tuas'
    k.prof('tuas', tumpul([(-14, z + 30), (14, z + 33.4), (22, z + 27), (34, z - turun * .35), (36, z - turun), (33, z - turun), (31, z - turun * .35), (19, z + 24), (12, z + 30.6), (-14, z + 27)], [1, 6, 6, 10, 1, 1, 10, 6, 6, 1]), 12, mat_tuas, 1.0, 2)
    k.titik['Tuas'] = (0, -10, z + 27)
    k.aktif = 'Pin'
    k.pena('pin', 6, z + 18, 1.3, 26, 'krom', 10, 0.2)
    bm = bmesh.new()
    n, m = 32, 8
    R, rr = 13.5, 1.2
    vs = [[bm.verts.new((-13 - rr + math.cos(2 * math.pi * j / m) * rr, 6 + (R + math.sin(2 * math.pi * j / m) * rr) * math.cos(2 * math.pi * i / n), z + 18 - R + (R + math.sin(2 * math.pi * j / m) * rr) * math.sin(2 * math.pi * i / n))) for j in range(m)] for i in range(n)]
    for i in range(n):
        for j in range(m):
            bm.faces.new((vs[i][j], vs[(i + 1) % n][j], vs[(i + 1) % n][(j + 1) % m], vs[i][(j + 1) % m]))
    k._obj('cincin', bm, 'krom', 0, 2, 35, 60)
    k.titik['Pin'] = (0, 6, z + 18)
    k.titik['TanganKa'] = (0, 0, -10)


def granat():
    k = Kit('granat')
    k.aktif = 'Badan'
    n = 26
    pr = []
    for i in range(n + 1):
        a = -math.pi / 2 + math.pi * i / n
        pr.append((math.sin(a) * 31.5, max(0.01, (abs(math.cos(a)) ** 0.86) * 32)))
    k.lathe('badan', pr, 'hijau', 0, 0, 48, 'z', tutup=False, halus=60)
    k.lathe('sabuk', [(-1.4, 32), (-0.8, 32.8), (0.8, 32.8), (1.4, 32)], 'hijau', 0, 0, 48, 'z', tutup=False)
    _sumbu(k, 28, 'hijau', 62)
    k.garis += [([(-26, 16), (26, 16)], 2.6, 0)]
    k.tulisan += [('GRENADE HAND', 0, 12, 4, 1), ('FRAG M67', 0, 6, 4, 1), ('COMP B', 0, -9, 4, 1), ('GRENADE HAND', 0, 12, 4, -1), ('FRAG M67', 0, 6, 4, -1)]
    return k


def kilat():
    k = Kit('kilat')
    k.aktif = 'Badan'
    b = k.lathe('badan', [(-58, 17), (-56, 19), (52, 19), (54, 17)], 'hijau', 0, 0, 44, 'z')
    al = []
    for zz in (-28, -9, 10, 29):
        for a in range(0, 360, 60):
            c = k.lathe('c', [(8, 5.4), (30, 5.4)], 'hijau', 0, zz, 18, 'x', daftar=False)
            k.putar(c, a + (30 if zz in (-9, 29) else 0), (0, 0, zz), 'Z')
            al.append(c)
    k.potong(b, *al, bevel=0.6)
    k.lathe('inti', [(-54, 12), (50, 12)], 'krom', 0, 0, 28, 'z')
    for z0, z1 in ((-66, -46), (40, 60)):
        k.lathe('hex', [(z0, 21), (z0 + 2, 23), (z1 - 2, 23), (z1, 21)], 'hijau', 0, 0, 6, 'z', halus=20)
    k.lathe('pita', [(-2.4, 19.15), (3.4, 19.15)], 'putih', 0, 0, 44, 'z', tutup=False)
    k.kel['Badan'].pop()
    _sumbu(k, 58, 'baja', 96)
    k.tulisan += [('STUN', 0, -56, 5, 1), ('M84', 0, 50, 6, 1), ('STUN', 0, -56, 5, -1)]
    return k


def asap():
    k = Kit('asap')
    k.aktif = 'Badan'
    k.lathe('badan', [(-58, 27), (-57, 29.6), (-54, 30.4), (-52, 29.6), (48, 29.6), (50, 30.4), (53, 30.4), (55, 28), (56, 24)], 'alu_mag', 0, 0, 48, 'z')
    k.lathe('pita', [(24, 29.9), (44, 29.9)], 'putih', 0, 0, 48, 'z', tutup=False)
    for i in range(4):
        a = math.radians(45 + i * 90)
        k.lathe('lubang', [(55.6, 3.6), (56.6, 3.6)], 'gelap', math.cos(a) * 17, math.sin(a) * 17, 14, 'z')
    _sumbu(k, 55, 'baja', 90)
    k.tulisan += [('M18', 0, 6, 11, 1), ('SMOKE', 0, -8, 9, 1), ('WHITE', 0, -21, 7, 1), ('M18', 0, 6, 11, -1), ('SMOKE', 0, -8, 9, -1), ('WHITE', 0, -21, 7, -1)]
    return k

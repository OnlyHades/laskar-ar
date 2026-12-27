# MP5A3 dan UMP45. mm, pelatuk y=0, laras z=0.
import math
from kit import *


def mp5():
    k = Kit('mp5')
    k.aktif = 'Badan'
    # receiver pelat: bentuk angka delapan (bawah: rumah baut, atas: pipa kokang)
    s = []
    for (y, f) in ((-104, .93), (-100, 1), (136, 1), (140, .96)):
        s.append(((0, y, 4), (1, 0, 0), (0, 0, 1), 17.0 * f, 18.5 * f, 3.2))
    r = k.loft('receiver', s, 'baja', 40, 0)
    c = k.prof('c', tumpul([(42, 2), (82, 2), (82, 17), (42, 17)], 4), 16, 'baja', 0, x=16, daftar=False)
    k.potong(r, c, bevel=0.5)
    k.lathe('pipa_kokang', [(-92, 11), (-90, 12.4), (286, 12.4), (288, 11.6)], 'baja', 0, 27, 32)
    for sd in (1, -1):
        k.prof('alur_p', tumpul([(-86, -8.5), (80, -8.5), (80, -4.5), (-86, -4.5)], 1.8), 1.8, 'baja', 0.6, 1, x=sd * 17.4)
        k.prof('alur_p2', tumpul([(-86, 14), (36, 14), (36, 18), (-86, 18)], 1.8), 1.8, 'baja', 0.6, 1, x=sd * 17.0)
        for y in (-40, -28):
            k.lathe('titik', [(0, 1.6), (1.2, 1.2)], 'baja', y, 9.5, 10, 'x')
            k.geser(k.kel['Badan'][-1], (sd * 17 if sd > 0 else -18.2, 0, 0))
    # kelompok pelatuk polimer
    k.prof('bawah', tumpul([(-92, -13), (60, -13), (60, -50), (44, -60), (-24, -60), (-70, -58), (-80, -40), (-92, -34)], [2, 0, 3, 6, 8, 10, 8, 5]), 30, 'polimer', 3.0, 3)
    k.gagang('gagang', [(-19, -52, -74, -50, 14.6, 3.2), (-23, -66, -78, -62, 15.0, 2.8), (-31, -88, -87, -82, 15.6, 2.6), (-41, -114, -97, -105, 16, 2.6), (-52, -142, -106, -127, 16.6, 2.8), (-56, -156, -108, -134, 16.4, 3.0)], 'polimer', 36, 1.8)
    k.prof('pelindung', tumpul([(-30, -56), (-24, -92), (-14, -101), (26, -101), (38, -92), (44, -56), (39, -56), (34, -89), (24, -96.5), (-12, -96.5), (-20, -89), (-25, -56)], [0, 6, 6, 6, 6, 0, 0, 5, 5, 5, 5, 0]), 14, 'polimer', 1.8, 2)
    k.lathe('pilih', [(14.5, 9), (15.5, 9.6), (18.5, 9.6), (19.2, 8.6)], 'polimer', -28, -30, 24, 'x')
    k.prof('pilih_tuas', tumpul([(-40, -18), (-30, -22), (-14, -40), (-20, -46), (-38, -32)], 4), 3, 'polimer', 1.0, 2, x=18.6)
    k.prof('pilih_tuas2', tumpul([(-40, -18), (-30, -22), (-14, -40), (-20, -46), (-38, -32)], 4), 3, 'polimer', 1.0, 2, x=-16.8)
    for y, z in ((57, -24), (57, -40)):
        k.pena('pin', y, z, 4.4, 33, 'baja', 18)
    # rumah magasin
    mw = k.prof('rumah_mag', tumpul([(60, -12), (106, -12), (106, -40), (102, -60), (66, -56)], [0, 4, 3, 2, 2]), 27, 'baja', 1.6, 2)
    c = k.prof('c', [(68, -70), (101, -70), (101, -16), (68, -16)], 21, 'baja', 0, daftar=False)
    k.potong(mw, c, bevel=0.5)
    k.prof('lekuk', tumpul([(70, -18), (98, -18), (96, -42), (73, -40)], 4), 28.6, 'baja', 0.8, 2)
    k.prof('tuas_mag', tumpul([(53, -44), (68, -44), (66, -60), (62, -73), (57, -76), (54, -70)], 2), 14, 'baja', 1.2, 2)
    # laras + moncong
    k.lathe('laras', [(130, 8.4), (290, 8.4), (291, 9.6), (300, 9.6), (301, 7.8), (318, 7.8), (319, 8.8), (330, 8.8), (332, 7.6), (332, 4.7), (322, 4.5)], 'baja', 0, 0, 32, tutup=False)
    for a in (0, 120, 240):
        o = k.kotak('kuping', 303, 316, 7, 11, 5, 'baja', 0.8)
        k.putar(o, a, (0, 0, 0), 'Y')
    # pelindung laras tropis
    s = []
    for (y, f) in ((139, .9), (142, 1), (276, 1.0), (282, .93)):
        s.append(((0, y, 3), (1, 0, 0), (0, 0, 1), 21.5 * f, 21 * f, 2.7))
    k.loft('pelindung_laras', s, 'polimer', 44, 0.8)
    for sd in (1, -1):
        for zz in (-9, 13):
            o = k.prof('tekstur', tumpul([(150, zz - 5), (270, zz - 5), (270, zz + 5), (150, zz + 5)], 2), 2.2, 'polimer', 0.5, 1, x=sd * 20.6)
            k.jadikan(o)
            al = [k.kotak('c', 153 + i * 4.4, 154.8 + i * 4.4, zz - 7, zz + 7, 3, 'polimer', 0, x=sd * 22.2, daftar=False) for i in range(26)]
            k.potong(o, *al)
    k.pena('pin_depan', 276, 14, 4, 40, 'baja', 16)
    # pejera berkerudung
    k.prof('dudukan_pejera', tumpul([(274, 10), (300, 10), (298, 42), (278, 42)], [2, 2, 4, 4]), 16, 'baja', 1.6, 2)
    k.lathe('kerudung', [(278, 11), (278, 14), (279, 15), (297, 15), (298, 14), (298, 11), (278, 11)], 'baja', 0, 54, 36, tutup=False)
    k.lathe('pejera', [(40, 1.8), (53, 1.3), (54, 1.0)], 'baja', 0, 287, 12, 'z')
    # drum pisir
    k.prof('alas_drum', tumpul([(-80, 38), (-36, 38), (-40, 47), (-76, 47)], 3), 24, 'baja', 1.6, 2)
    dr = k.lathe('drum', [(-12, 10.5), (-10, 12.4), (10, 12.4), (12, 10.5)], 'baja', -58, 52, 28, 'x')
    k.putar(dr, 90, (0, -58, 52), 'Z')
    c = k.lathe('c', [(-90, 2.6), (-20, 2.6)], 'baja', 0, 54, 16, daftar=False)
    c2 = k.kotak('c', -90, -20, 58, 70, 7, 'baja', 0, daftar=False)
    k.potong(dr, c, c2, bevel=0.5)
    # tutup belakang + popor tarik
    k.prof('tutup_belakang', tumpul([(-128, -14), (-98, -14), (-98, 40), (-112, 40), (-128, 14)], [4, 0, 0, 4, 6]), 35, 'polimer', 2.6, 3)
    k.prof('kait_popor', tumpul([(-134, -40), (-104, -34), (-100, -14), (-134, -14)], [6, 5, 0, 3]), 22, 'polimer', 2.4, 2)
    for sd in (1, -1):
        k.prof('batang_popor', tumpul([(-306, -9), (-100, -9), (-100, 4), (-306, 4)], 2), 6, 'baja', 1.6, 2, x=sd * 19.5)
    k.prof('kepala_popor', tumpul([(-300, 10), (-300, -14), (-318, -34), (-322, -88), (-334, -93), (-345, -84), (-348, 12), (-340, 24), (-316, 23)], [6, 8, 14, 6, 6, 8, 8, 8, 8]), 45, 'polimer', 4.5, 3)
    k.prof('karet_popor', tumpul([(-341, 20), (-347, 14), (-345, -82), (-336, -90)], 3), 36, 'karet', 2, 2)

    k.aktif = 'Tuas'
    o = k.lathe('tuas_kokang', [(10, 5.2), (14, 4.4), (22, 4.4), (30, 6.2), (40, 6.4), (43, 4.6)], 'polimer', 196, 27, 20, 'x')
    k.putar(o, 180, (0, 196, 27), 'Z')
    k.putar(o, -25, (0, 196, 27), 'Y')
    k.titik['Tuas'] = (0, 196, 27)
    k.aktif = 'Baut'
    k.lathe('baut', [(24, 10), (26, 12), (76, 12), (78, 10.4)], 'krom', 1, 4, 28)
    k.kotak('ekstraktor', 52, 78, 5, 9, 4, 'baja', 0.6, x=11.4)
    k.titik['Baut'] = (0, 50, 4)
    k.aktif = 'Pelatuk'
    k.prof('pelatuk', tumpul([(-3, -56), (6, -56), (5.5, -68), (8, -80), (13, -88), (10, -90.5), (3, -83), (-1.5, -70)], [0, 0, 4, 5, 1.4, 1.4, 6, 6]), 8, 'polimer', 1.6, 2)
    k.titik['Pelatuk'] = (0, 2, -55)
    k.aktif = 'Magasin'
    d, b = busur_mag((84.5, -14), 4, 560, 196, 32, 12)
    k.prof('mag', d + b[::-1], 20.4, 'baja', 2.2, 3)
    m1, _ = busur_mag((84.5, -14), 4, 560, 196, 0.001, 12)
    for s in (1, -1):
        d2, b2 = busur_mag((85.5, -44), 7, 560, 158, 9, 12)
        k.prof('rusuk', d2 + b2[::-1], 1.6, 'baja', 0.7, 2, x=s * 10.4)
    ud, ub = Vector(d[-1]), Vector(b[-1])
    ar = (Vector(d[-1]) - Vector(d[-2])).normalized()
    sm = (ud - ub).normalized()
    k.prof('alas', tumpul([tuple(ud - ar * 2 + sm * 2), tuple(ud + ar * 4 + sm * 2), tuple(ub + ar * 4 - sm * 2), tuple(ub - ar * 2 - sm * 2)], 1.2), 24, 'baja', 1.0, 2)
    k.lathe('peluru', [(72, 4.8), (73, 4.9), (91, 4.7)], 'kuningan', 3, -9.5, 18)
    k.lathe('proyektil', [(91, 4.5), (97, 3.6), (101, 1.6), (102, 0.4)], 'tembaga', 3, -9.5, 18)
    k.titik['Magasin'] = (0, 84, -40)
    k.titik['Keluar'] = (18, 62, 8)
    k.titik['Moncong'] = (0, 334, 0)
    k.titik['Bidik'] = (0, -72, 54)
    k.titik['TanganKi'] = (0, 214, -20)
    k.titik['TanganKa'] = (0, -52, -92)
    k.tulisan += [('S', -36, -48, 4.4, 1), ('E', -8, -32, 4.4, 1), ('F', -8, -22, 4.4, 1), ('KAL. 9MM X 19', 108, 27, 4.0, -1), ('LK 5 0426', 20, 2, 4.0, -1)]
    return k


def ump45():
    k = Kit('ump45')
    k.aktif = 'Badan'
    r = k.prof('receiver', tumpul([(-128, -18), (214, -18), (214, 26), (-120, 26), (-130, 14)], [2, 2, 6, 7, 6]), 40, 'polimer', 5.0, 3)
    c = k.prof('c', tumpul([(38, -2), (88, -2), (88, 15), (38, 15)], 2.5), 16, 'polimer', 0, x=19, daftar=False)
    k.potong(r, c, bevel=0.6)
    k.rel('rel', -110, 60, 25.5, 'polimer')
    k.prof('bawah', tumpul([(-120, -17), (112, -17), (110, -44), (98, -92), (56, -88), (48, -54), (30, -50), (-22, -50), (-60, -56), (-92, -44), (-122, -34)], [2, 0, 4, 4, 4, 6, 4, 5, 8, 8, 5]), 33, 'polimer', 3.4, 3)
    c = k.prof('c', [(58, -110), (94, -110), (92, -20), (62, -20)], 25, 'polimer', 0, daftar=False)
    k.potong(k.kel['Badan'][-1], c, bevel=0.8)
    k.gagang('gagang', [(-22, -46, -72, -44, 15, 3.0), (-26, -62, -78, -56, 15.4, 2.7), (-34, -86, -88, -78, 16, 2.6), (-43, -112, -98, -102, 16.4, 2.7), (-52, -138, -106, -124, 16.8, 3.0)], 'polimer', 36, 1.8)
    k.prof('pelindung', tumpul([(-32, -48), (-26, -84), (-14, -95), (40, -95), (54, -84), (56, -48), (50, -48), (48, -82), (38, -89.5), (-12, -89.5), (-21, -82), (-27, -48)], [0, 7, 7, 7, 6, 0, 0, 6, 6, 6, 6, 0]), 15, 'polimer', 2.0, 2)
    # pelindung depan bergerigi
    s = []
    for (y, f) in ((210, .95), (214, 1), (300, .98), (308, .88)):
        s.append(((0, y, 0), (1, 0, 0), (0, 0, 1), 20 * f, 24 * f, 3.6))
    k.loft('pelindung_laras', s, 'polimer', 44, 1.0)
    for sd in (1, -1):
        for i in range(8):
            k.prof('gigi', tumpul([(222 + i * 10, -18), (227 + i * 10, -18), (227 + i * 10, 16), (222 + i * 10, 16)], 1.6), 2.4, 'polimer', 0.8, 2, x=sd * 20.2)
    k.lathe('laras', [(300, 9), (352, 9), (353, 10.2), (362, 10.2), (364, 9), (364, 6), (350, 5.7)], 'baja', 0, 4, 32, tutup=False)
    # pisir dan pejera
    k.prof('pisir_kaki', tumpul([(-104, 34), (-84, 34), (-86, 43.5), (-102, 43.5)], [1, 1, 2, 2]), 20, 'polimer', 1.4, 2)
    k.lathe('pisir', [(-99, 2.6), (-99, 8.2), (-98, 9.2), (-91, 9.2), (-90, 8.2), (-90, 2.6), (-99, 2.6)], 'polimer', 0, 50, 36, tutup=False)
    k.prof('alas_pejera', tumpul([(272, 22), (302, 22), (298, 44), (278, 44)], [1, 1, 4, 4]), 18, 'polimer', 2, 2)
    k.lathe('kerudung', [(280, 9), (280, 11.6), (297, 11.6), (297, 9), (280, 9)], 'polimer', 0, 50, 32, tutup=False)
    k.lathe('pejera', [(38, 1.7), (49, 1.3), (50, 1.0)], 'baja', 0, 288, 12, 'z')
    # popor lipat rangka
    k.prof('engsel', tumpul([(-146, -16), (-126, -16), (-126, 20), (-140, 20)], [3, 0, 0, 5]), 34, 'polimer', 3, 2)
    o = k.prof('popor', tumpul([(-140, 18), (-336, 22), (-346, 14), (-350, -92), (-338, -100), (-322, -92), (-306, -30), (-144, -14)], [3, 8, 8, 8, 8, 10, 18, 4]), 20, 'polimer', 4, 3)
    c = k.prof('c', tumpul([(-160, 6), (-322, 9), (-328, -2), (-310, -18), (-160, -4)], [3, 6, 6, 8, 3]), 50, 'polimer', 0, daftar=False)
    k.potong(o, c, bevel=1.6, seg=2)
    k.prof('karet', tumpul([(-338, 24), (-352, 14), (-356, -90), (-342, -102)], 6), 34, 'karet', 3.4, 3)
    k.lathe('pilih', [(16, 8), (17, 9), (20, 9), (21, 8)], 'polimer', -30, -32, 24, 'x')
    k.prof('pilih_t', tumpul([(-34, -26), (-8, -30), (-8, -35), (-34, -38)], [4, 2, 2, 4]), 4, 'polimer', 1.2, 2, x=20)
    for y, z in ((104, -30), (-112, -26)):
        k.pena('pin', y, z, 4.4, 35, 'baja', 18)
    k.aktif = 'Tuas'
    o = k.lathe('tuas', [(16, 5), (20, 4.4), (28, 4.6), (38, 6.0), (41, 4.2)], 'polimer', 176, 15, 20, 'x')
    k.putar(o, 180, (0, 176, 15), 'Z')
    k.titik['Tuas'] = (0, 176, 15)
    k.aktif = 'Baut'
    k.lathe('baut', [(26, 11), (28, 13), (84, 13), (86, 11)], 'krom', 2, 5, 28)
    k.titik['Baut'] = (0, 50, 4)
    k.aktif = 'Pelatuk'
    k.prof('pelatuk', tumpul([(-3, -47), (7, -47), (6, -60), (8.5, -72), (13, -80), (10, -82.5), (3, -75), (-1.5, -62)], [0, 0, 4, 5, 1.4, 1.4, 6, 6]), 8, 'polimer', 1.6, 2)
    k.titik['Pelatuk'] = (0, 2, -46)
    k.aktif = 'Magasin'
    k.prof('mag', tumpul([(61, -14), (93, -14), (107, -216), (75, -214)], [2, 2, 3, 3]), 23.6, 'polimer', 2.4, 3)
    for s in (1, -1):
        for i in range(5):
            y = 78 + i * 2.3
            k.kotak('jendela', y, y + 8, -96 - i * 24 - 4, -96 - i * 24, 1.4, 'gelap', 0.3, x=s * 11.7, seg=1)
    k.prof('alas', tumpul([(72, -212), (110, -215), (111, -225), (73, -222)], 2.5), 28, 'polimer', 2, 2)
    k.lathe('peluru', [(64, 5.8), (65, 6), (85, 5.8)], 'kuningan', 3, -9, 18)
    k.lathe('proyektil', [(85, 5.6), (91, 4.8), (96, 2.4), (97, 0.6)], 'tembaga', 3, -9, 18)
    k.titik['Magasin'] = (0, 78, -40)
    k.titik['Keluar'] = (20, 64, 7)
    k.titik['Moncong'] = (0, 366, 4)
    k.titik['Bidik'] = (0, -98, 50)
    k.titik['TanganKi'] = (0, 246, -25)
    k.titik['TanganKa'] = (0, -52, -84)
    k.tulisan += [('S', -40, -22, 4, 1), ('E', -14, -22, 4, 1), ('CAL .45 AUTO', 150, 6, 5.0, -1), ('LASKAR ARMORY', 150, -3, 3.6, -1)]
    return k

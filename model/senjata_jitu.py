# Senapan jitu: AWM, SVD, M110, Kar98k. mm, pelatuk y=0, laras z=0.
import math
from kit import *
import senjata_ar as ar


def teropong(k, yb, yd, z, r_ob=28, r_tb=17, r_ok=21, mat='anod', dudukan=(), cincin='anod', zrel=22, w_cincin=24):
    """Teropong bidik: yb = lensa mata, yd = lensa depan."""
    k.aktif = 'Badan'
    k.lathe('teropong', [(yb, r_ok - 4), (yb, r_ok - 1), (yb + 2, r_ok), (yb + 34, r_ok), (yb + 36, r_ok - 1.4), (yb + 40, r_ok - 1.4), (yb + 42, r_ok + 0.6), (yb + 58, r_ok + 0.6), (yb + 60, r_ok - 1.2), (yb + 66, r_ok - 1.6), (yb + 84, r_tb),
                         (yd - 124, r_tb), (yd - 62, r_ob - 0.8), (yd - 60, r_ob), (yd - 3, r_ob), (yd, r_ob - 1), (yd, r_ob - 4), (yd - 60, r_ob - 5), (yd - 120, r_tb - 3), (yb + 80, r_tb - 3), (yb + 30, r_ok - 4), (yb, r_ok - 4)], mat, 0, z, 48, tutup=False)
    for i in range(18):
        o = k.kotak('gigi%d' % i, yb + 44, yb + 56, r_ok - 0.2, r_ok + 1.6, 2.6, mat, 0.4, seg=1)
        k.geser(o, (0, 0, z))
        k.putar(o, i * 20, (0, 0, z), 'Y')
    ym = (yb + 84 + yd - 124) / 2
    k.lathe('pelana', [(ym - 22, r_tb + .5), (ym - 20, r_tb + 3), (ym + 20, r_tb + 3), (ym + 22, r_tb + .5)], mat, 0, z, 40)
    k.lathe('kenop_atas', [(z + r_tb, 11), (z + r_tb + 5, 11), (z + r_tb + 6, 13), (z + r_tb + 22, 13), (z + r_tb + 24, 11.5)], mat, 0, ym, 30, 'z')
    k.lathe('kenop_kanan', [(r_tb, 11), (r_tb + 5, 11), (r_tb + 6, 13), (r_tb + 19, 13), (r_tb + 21, 11.5)], mat, ym, z, 30, 'x')
    o = k.lathe('kenop_kiri', [(r_tb, 12), (r_tb + 5, 12), (r_tb + 6, 14.5), (r_tb + 14, 14.5), (r_tb + 16, 13)], mat, ym, z, 30, 'x')
    k.putar(o, 180, (0, ym, z), 'Z')
    for i in range(20):
        a = math.radians(i * 18)
        k.lathe('g', [(z + r_tb + 8, 0.9), (z + r_tb + 21, 0.9)], mat, math.cos(a) * 13, ym + math.sin(a) * 13, 6, 'z')
    for y in dudukan:
        k.lathe('cincin', [(y - 11, r_tb + 2), (y - 10, r_tb + 4), (y + 10, r_tb + 4), (y + 11, r_tb + 2)], cincin, 0, z, 40)
        k.prof('kaki', tumpul([(y - 11, zrel - 2), (y + 11, zrel - 2), (y + 11, z - r_tb + 2), (y - 11, z - r_tb + 2)], 1.5), w_cincin, cincin, 1.2, 2)
        for s in (1, -1):
            k.prof('jepit', tumpul([(y - 11, zrel - 3), (y + 11, zrel - 3), (y + 11, zrel + 9), (y - 11, zrel + 9)], 2), 5, cincin, 1.2, 2, x=s * 14)
            k.prof('sayap', tumpul([(y - 10, z - 4), (y + 10, z - 4), (y + 10, z + 4), (y - 10, z + 4)], 1.5), 7, cincin, 1.0, 2, x=s * (r_tb + 5))
            for dy in (-5.5, 5.5):
                k.lathe('sk', [(z + 3, 2.6), (z + 5.4, 2.6), (z + 6, 2.2)], 'baja', s * (r_tb + 5.6), y + dy, 12, 'z')
        k.pena('baut', y, zrel + 3, 5, 39, 'baja', 6)
    k.aktif = 'Kaca'
    k.lathe('kaca1', [(yb + 6, r_ok - 3.8), (yb + 5, 0.0001)], 'kaca', 0, z, 32, tutup=False)
    k.lathe('kaca2', [(yd - 12, r_ob - 4), (yd - 10, 0.0001)], 'kaca', 0, z, 32, tutup=False)
    k.aktif = 'Badan'
    k.titik['Bidik'] = (0, yb, z)
    k.titik['Teropong'] = (0, yb, z)


def awm():
    k = Kit('awm')
    k.aktif = 'Badan'
    # popor lubang jempol
    luar = [(-318, 2), (-250, 4), (-206, 4), (-168, -4), (-140, -12), (-120, -16), (-100, -14), (-60, -8), (-40, -6), (330, -6), (346, -10), (346, -34), (334, -44), (250, -48), (180, -52), (128, -58), (52, -60), (34, -60),
            (30, -52), (-14, -50), (-28, -56), (-38, -78), (-54, -128), (-62, -142), (-108, -146), (-122, -140), (-136, -122), (-160, -112), (-220, -120), (-318, -134)]
    jr = [4, 8, 8, 14, 14, 14, 10, 6, 4, 6, 6, 8, 10, 14, 20, 14, 6, 6, 5, 8, 10, 16, 14, 8, 8, 12, 14, 18, 20, 5]
    pop = k.prof('popor', tumpul(luar, jr, 5), 50, 'hijau', 9.0, 4, sudut=30)
    lub = [(-84 + 25 * math.cos(math.radians(a)) * (1.18 if math.cos(math.radians(a)) < 0 else 1), -58 + 27 * math.sin(math.radians(a))) for a in range(0, 360, 15)]
    c = k.prof('c', lub, 90, 'hijau', 0, daftar=False)
    k.potong(pop, c, bevel=5.0, seg=3)
    # sambungan dua cangkang popor
    k.garis += [([(-318, -62), (-160, -62)], 0.9, 0), ([(-30, -30), (330, -28)], 0.0001, 0)]
    for (y, z) in ((-280, -40), (-196, -36), (-30, -26), (40, -34), (170, -28), (300, -26)):
        for s in (1, -1):
            k.lathe('mur', [(0, 6.4), (1.2, 6.4), (1.8, 5.6)], 'baja', y, z, 24, 'x')
            o = k.kel['Badan'][-1]
            c = k.lathe('c', [(0.6, 3.0), (4, 3.0)], 'baja', y, z, 6, 'x', daftar=False)
            k.potong(o, c)
            if s < 0:
                k.putar(o, 180, (0, y, z), 'Z')
            k.geser(o, (s * 24.4, 0, 0))
    # sandaran pipi, pengatur, dan bantalan
    k.prof('pipi', tumpul([(-308, 14), (-182, 14), (-172, 20), (-182, 28), (-306, 27), (-314, 20)], [4, 4, 4, 6, 6, 4]), 40, 'polimer', 6, 3)
    for y in (-282, -206):
        k.lathe('tiang', [(-6, 4), (16, 4)], 'baja', 0, y, 16, 'z')
    for i, (y0, y1, m) in enumerate(((-326, -318, 'polimer'), (-336, -327.5, 'polimer'))):
        k.prof('sela%d' % i, tumpul([(y0, 3), (y1, 3), (y1, -134), (y0, -132)], 2.5), 46, m, 2.0, 2)
    k.prof('bantalan', tumpul([(-337, 5), (-352, 0), (-358, -30), (-356, -104), (-350, -136), (-337, -136)], [2, 6, 10, 10, 6, 2]), 47, 'karet', 5, 3)
    # aksi (receiver) sisi rata
    r = k.prof('aksi', tumpul([(-128, -7), (118, -7), (118, 16), (112, 20), (-120, 20), (-128, 14)], [0, 0, 2, 3, 3, 4]), 36, 'baja', 5, 3)
    c = k.prof('c', tumpul([(18, -4), (104, -4), (104, 14), (18, 14)], 4), 18, 'baja', 0, x=17, daftar=False)
    k.potong(r, c, bevel=0.7)
    k.rel('rel', -118, 112, 20.5, 'baja')
    k.lathe('selubung_belakang', [(-148, 9), (-146, 12), (-130, 13), (-127, 13)], 'baja', 0, 0, 28)
    k.lathe('pengaman', [(17, 4), (24, 4), (25, 3)], 'baja', -118, 2, 14, 'x')
    # laras berat beralur
    lr = k.lathe('laras', [(116, 16), (120, 14.6), (170, 13.8), (770, 11.2), (772, 10.6)], 'baja', 0, 0, 48)
    al = []
    for a in range(0, 360, 60):
        c = k.lathe('c', [(214, 0.4), (226, 3.2), (704, 3.2), (716, 0.4)], 'baja', 0, 14.2, 12, daftar=False)
        k.putar(c, a + 30, (0, 0, 0), 'Y')
        al.append(c)
    k.potong(lr, *al)
    # rem moncong
    o = k.lathe('rem', [(768, 12), (770, 15.5), (786, 16.5), (842, 16.5), (846, 14.5), (846, 5.6), (768, 5.6), (768, 12)], 'baja', 0, 0, 40, tutup=False)
    al = [k.prof('c', tumpul([(790 + i * 17, -10.5), (799 + i * 17, -10.5), (803 + i * 17, 10.5), (794 + i * 17, 10.5)], 2.4), 60, 'baja', 0, daftar=False) for i in range(3)]
    k.potong(o, *al, bevel=0.7)
    # rel depan dan kaki lipat
    k.prof('jembatan', tumpul([(196, -6), (330, -6), (322, 16), (206, 16)], [2, 2, 4, 4]), 26, 'hijau', 2, 2)
    k.prof('dudukan_kaki', tumpul([(300, -46), (340, -44), (338, -62), (304, -64)], 4), 30, 'baja', 2, 2)
    for s in (1, -1):
        o = k.lathe('kaki', [(110, 5), (112, 7), (180, 7), (182, 9), (196, 9), (198, 6), (300, 6), (302, 7.6), (318, 7.6), (320, 5)], 'baja', s * 17, -60, 20)
    # pelindung pelatuk
    k.prof('pelindung', tumpul([(-24, -46), (-20, -66), (-10, -78), (32, -78), (42, -66), (44, -50), (39, -50), (37, -64), (30, -73.5), (-8, -73.5), (-15.5, -64), (-19, -46)], [0, 7, 8, 8, 6, 0, 0, 5, 6, 6, 6, 0]), 14, 'baja', 1.4, 2)
    k.titik['Moncong'] = (0, 848, 0)
    k.titik['Keluar'] = (19, 64, 6)
    k.titik['TanganKi'] = (0, 200, -52)
    k.titik['TanganKa'] = (0, -56, -86)

    k.aktif = 'Pelatuk'
    k.prof('pelatuk', tumpul([(-3, -46), (6, -46), (5, -56), (7, -64), (11.5, -70), (9, -72.5), (2.6, -67), (-1.4, -56)], [0, 0, 4, 4, 1.4, 1.4, 5, 5]), 7, 'baja', 1.3, 2)
    k.titik['Pelatuk'] = (0, 2, -44)
    k.aktif = 'Baut'
    k.lathe('baut', [(-126, 8.6), (-125, 9.6), (98, 9.6), (100, 8.6)], 'krom', 0, 2, 28)
    o = k.lathe('tangkai', [(8, 5.6), (14, 5.0), (44, 4.4), (50, 5.2), (54, 9.0), (60, 11.4), (68, 11.8), (75, 10.0), (79, 5.0), (80, 0.01)], 'baja', -102, 2, 24, 'x', tutup=False)
    k.putar(o, 32, (0, -102, 2), 'Y')
    k.titik['Baut'] = (0, -102, 2)
    k.aktif = 'Magasin'
    k.prof('mag', tumpul([(54, -30), (124, -30), (126, -96), (122, -101), (54, -96)], [2, 2, 4, 3, 4]), 25, 'baja', 2.2, 3)
    for s in (1, -1):
        k.prof('rusuk', tumpul([(62, -64), (118, -64), (118, -90), (62, -87)], 3), 1.8, 'baja', 0.8, 2, x=s * 12.6)
    k.lathe('peluru', [(56, 7.2), (57, 7.4), (108, 6.8), (112, 4.8), (118, 4.7)], 'kuningan', 4, -20, 20)
    k.titik['Magasin'] = (0, 88, -50)
    teropong(k, -136, 236, 62, r_ob=31, r_tb=17, r_ok=22, dudukan=(-22, 86), zrel=26)
    k.tulisan += [('.338 LAPUA MAGNUM', 66, -1, 3.8, -1), ('LASKAR ARMORY', -60, 4, 3.6, -1), ('AWM 0426', -60, -2, 3.6, -1)]
    k.garis = [g for g in k.garis if g[1] > 0.01]
    return k


def svd():
    k = Kit('svd')
    k.aktif = 'Badan'
    r = k.prof('receiver', tumpul([(-72, -46), (224, -46), (226, -40), (226, 6), (-60, 6), (-74, -8)], [5, 2, 0, 0, 4, 6]), 33, 'baja', 2.0, 2)
    for s in (1, -1):
        for (a, b, z0, z1) in ((10, 88, -34, -26), (108, 180, -40, -32), (196, 214, -30, -10)):
            c = k.prof('c', tumpul([(a, z0), (b, z0), (b, z1), (a, z1)], 3), 3, 'baja', 0, x=s * 17.2, daftar=False)
            k.potong(r, c, bevel=0.6)
    bm = bmesh.new()
    n = 12
    pr = [(math.cos(math.pi * i / n) * 15.6, math.sin(math.pi * i / n) * 18) for i in range(n + 1)]
    rg = []
    for (y, f) in ((-66, .3), (-62, .62), (-50, .9), (-40, 1), (60, 1), (62, 1.04), (70, 1.04), (72, 1), (120, 1), (122, 1.04), (130, 1.04), (132, 1), (224, 1), (225, .96)):
        rg.append([bm.verts.new((p[0] * f, y, 5 + p[1] * f)) for p in pr])
    for a, b in zip(rg, rg[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    bm.faces.new(rg[0])
    bm.faces.new(rg[-1])
    k._obj('tutup', bm, 'baja', 0, 2, 35, 45)
    k.prof('celah', tumpul([(66, 2), (196, 2), (196, 13), (66, 13)], 4), 2.4, 'gelap', 0, 1, x=15.4)
    # rel dudukan samping
    k.prof('rel_samping', tumpul([(6, -26), (112, -26), (112, -8), (6, -8)], 2), 6, 'baja', 1, 2, x=-18.5)
    k.pena('sumbu', -20, -16, 6, 39, 'baja')
    k.prof('pemilih', tumpul([(-28, -22), (-14, -23), (66, 4), (68, 10), (50, 10), (-24, -9)], [5, 5, 2, 2, 3, 5]), 2.4, 'baja', 0.7, 2, x=18.4)
    k.prof('pelindung', tumpul([(-6, -46), (-6, -74), (2, -86), (40, -86), (46, -78), (46, -46), (42, -46), (42, -76), (38, -82), (4, -82), (-2, -73), (-2, -46)], [0, 8, 8, 5, 5, 0, 0, 5, 4, 7, 7, 0]), 12, 'baja', 0.9, 2)
    k.prof('penahan_mag', tumpul([(84, -46), (96, -46), (95, -66), (90, -74), (86, -66)], 2), 13, 'baja', 1.2, 2)
    # popor kayu berlubang
    luar = [(-10, -16), (-40, -20), (-110, -14), (-318, -14), (-318, -122), (-312, -126), (-250, -116), (-160, -106), (-112, -104), (-90, -122), (-78, -130), (-42, -128), (-34, -118), (-28, -84), (-8, -50)]
    jr = [2, 10, 8, 4, 5, 5, 14, 20, 14, 14, 8, 6, 8, 12, 4]
    p = k.prof('popor', tumpul(luar, jr, 5), 40, 'kayu', 8, 4, sudut=30)
    c = k.prof('c', tumpul([(-78, -38), (-196, -30), (-194, -86), (-164, -92), (-92, -90), (-76, -70)], [12, 10, 12, 12, 14, 12], 5), 80, 'kayu', 0, daftar=False)
    k.potong(p, c, bevel=5, seg=3)
    k.prof('pelat', tumpul([(-317, -14), (-324, -18), (-325, -120), (-317, -126)], 2.5), 40, 'baja', 2.4, 2)
    k.prof('pipi', tumpul([(-122, -18), (-246, -18), (-250, -8), (-240, 8), (-130, 8), (-120, -4)], [3, 3, 6, 8, 8, 6]), 40, 'karet', 7, 3)
    # pelindung laras kayu berlubang
    s = [((0, y, zc), (1, 0, 0), (0, 0, 1), hw, hh, e) for (y, zc, hw, hh, e) in ((226, -4, 19, 28, 3), (234, -4, 21, 31, 2.7), (290, -4, 21.5, 31, 2.6), (340, -1, 19.5, 27, 2.6), (508, 1, 17.5, 24, 2.6), (514, 1, 16.5, 23, 2.8))]
    h = k.loft('pelindung', s, 'kayu', 44, 1.0)
    al = []
    for i in range(3):
        for z in (10, -8):
            y0 = 352 + i * 54 + (14 if z < 0 else 0)
            al.append(k.prof('c', tumpul([(y0, z - 3), (y0 + 30, z - 3), (y0 + 30, z + 3), (y0, z + 3)], 2.9), 80, 'kayu', 0, daftar=False))
    k.potong(h, *al, bevel=0.8)
    k.lathe('dalam', [(228, 14), (510, 14)], 'gelap', 0, 1, 20)
    k.prof('gelang_blk', tumpul([(213, -40), (227, -40), (227, 26), (213, 26)], 3), 40, 'baja', 2, 2)
    k.lathe('gelang_dpn', [(510, 21), (512, 23.4), (520, 23.4), (522, 20)], 'baja', 0, 1, 36)
    # blok gas
    k.prof('blok_gas', tumpul([(530, -12), (612, -12), (618, -4), (618, 8), (604, 28), (536, 28)], [3, 4, 4, 5, 6, 3]), 20, 'baja', 2.4, 2)
    k.lathe('pengatur_gas', [(520, 8), (522, 9.4), (548, 9.4), (550, 8)], 'baja', 0, 19, 24)
    k.lathe('laras', [(224, 10), (720, 8.4), (848, 8.0)], 'baja', 0, 0, 36)
    k.lathe('gelang_p', [(790, 10), (792, 11.6), (824, 11.6), (826, 10)], 'baja', 0, 0, 28)
    k.prof('tiang_p', tumpul([(794, 4), (822, 4), (816, 32), (800, 32)], [0, 0, 4, 4]), 11, 'baja', 1.6, 2)
    k.lathe('ker', [(800, 9), (800, 11.2), (816, 11.2), (816, 9), (800, 9)], 'baja', 0, 42, 32, tutup=False)
    k.lathe('pejera', [(28, 1.7), (41, 1.3), (42, 1.0)], 'baja', 0, 808, 12, 'z')
    o = k.lathe('penyembur', [(846, 9.4), (848, 11), (918, 11), (920, 10), (920, 6.4), (846, 6.4), (846, 9.4)], 'baja', 0, 0, 36, tutup=False)
    al = []
    for a in (0, 72, 144, 216, 288):
        c = k.kotak('c', 858, 908, 0, 20, 4.4, 'baja', 0, daftar=False)
        k.putar(c, a, (0, 0, 0), 'Y')
        al.append(c)
    k.potong(o, *al, bevel=0.5)
    k.prof('takik_alas', tumpul([(214, 22), (272, 24), (268, 30), (218, 32)], 2), 14, 'baja', 1, 2)
    k.titik['Moncong'] = (0, 922, 0)
    k.titik['Keluar'] = (18, 150, 8)
    k.aktif = 'Pelatuk'
    k.prof('pelatuk', tumpul([(12, -44), (22, -44), (21, -58), (23.5, -70), (28, -77), (25, -79.5), (18.5, -72), (13.5, -58)], [0, 0, 4, 5, 1.4, 1.4, 6, 6]), 7.4, 'baja', 1.3, 2)
    k.titik['Pelatuk'] = (0, 17, -42)
    k.aktif = 'Baut'
    k.lathe('pembawa', [(66, 9.5), (68, 11), (194, 11), (196, 10)], 'krom', 1.0, 6, 28)
    o = k.lathe('tuas', [(10, 5.4), (15, 5.0), (26, 3.8), (38, 4.2), (43, 5.2), (46, 3)], 'baja', 188, 7, 20, 'x')
    k.titik['Baut'] = (0, 130, 7)
    k.aktif = 'Magasin'
    k.prof('mag', tumpul([(100, -30), (188, -30), (194, -128), (188, -135), (106, -124)], [2, 2, 5, 4, 5]), 24, 'baja', 2.4, 3)
    for s in (1, -1):
        for y in (118, 136, 154, 172):
            k.prof('rusuk', tumpul([(y - 3.4, -54), (y + 3.4, -54), (y + 4.4, -98), (y - 2.4, -97)], 3), 2.2, 'baja', 0.9, 2, x=s * 12.2)
        k.prof('rusuk2', tumpul([(110, -104), (186, -110), (186, -118), (110, -111)], 3), 2.2, 'baja', 0.9, 2, x=s * 12.2)
    k.lathe('peluru', [(104, 6), (105, 6.2), (150, 5.6), (155, 4.3), (160, 4.2)], 'kuningan', 4, -20, 20)
    k.lathe('proyektil', [(160, 4), (166, 3.4), (174, 1.8), (177, 0.5)], 'tembaga', 4, -20, 20)
    k.titik['Magasin'] = (0, 144, -50)
    # PSO-1
    k.aktif = 'Badan'
    zc = 60
    k.lathe('pso', [(-142, 15), (-142, 20.5), (-139, 22), (-88, 22), (-86, 20), (-60, 19), (-56, 17), (-46, 17), (120, 17), (140, 25), (144, 26), (262, 26), (266, 25), (266, 22), (140, 20), (120, 14), (-46, 14), (-100, 15), (-142, 15)], 'baja', 0, zc, 44, tutup=False)
    k.lathe('karet_mata', [(-154, 17), (-154, 23), (-150, 24), (-96, 24), (-92, 22.4), (-96, 21), (-140, 18), (-154, 17)], 'karet', 0, zc, 40, tutup=False)
    k.lathe('kenop1', [(zc + 15, 13), (zc + 26, 13), (zc + 27, 15), (zc + 35, 15), (zc + 37, 13)], 'baja', 0, 72, 30, 'z')
    k.lathe('kenop2', [(15, 13), (24, 13), (25, 15), (33, 15), (35, 13)], 'baja', 72, zc, 30, 'x')
    k.prof('kaki_pso', tumpul([(30, -20), (100, -20), (104, 20), (100, zc - 12), (40, zc - 12), (28, 20)], [3, 3, 8, 4, 4, 8]), 9, 'baja', 2, 2, x=-23)
    k.prof('kaki_pso2', tumpul([(40, zc - 22), (100, zc - 22), (100, zc - 8), (40, zc - 8)], 3), 34, 'baja', 2, 2, x=-10)
    k.aktif = 'Kaca'
    k.lathe('kaca1', [(-138, 15), (-139, 0.0001)], 'kaca', 0, zc, 32, tutup=False)
    k.lathe('kaca2', [(254, 21.6), (256, 0.0001)], 'kaca', 0, zc, 32, tutup=False)
    k.titik['Bidik'] = (0, -154, zc)
    k.titik['Teropong'] = (0, -154, zc)
    k.titik['TanganKi'] = (0, 300, -36)
    k.titik['TanganKa'] = (0, -52, -78)
    k.tulisan += [('LK 1963', 160, -2, 4.4, -1), ('0426', 160, -9, 4.4, -1)]
    return k


def m110():
    k = Kit('m110')
    ar.rangka(k, mag_tinggi=128, tebal_mag=26, lebar_mag=62, mat='pasir', lurus=True)
    # magasin 20 butir lurus, warna abu
    k.aktif = 'Badan'
    for o in k.kel['Badan']:
        if o['mat'] == 'polimer':
            o['mat'] = 'pasir'
    k.gagang('popor', [(-66, -26, -66, 17, 15, 2.6), (-84, -28, -84, 18, 16, 2.7), (-150, -48, -150, 18.5, 18, 2.8), (-250, -80, -250, 19, 20, 3.0), (-322, -104, -322, 19, 21, 3.3)], 'pasir', 40, 1.0)
    k.prof('bantalan', tumpul([(-321, 20), (-331, 17), (-331, -102), (-321, -106)], 3), 42, 'pasir', 2.4, 2)
    for s in (1, -1):
        k.lathe('kenop_popor', [(0, 15), (4, 15), (5, 14)], 'polimer', -284, -50, 24, 'x')
        o = k.kel['Badan'][-1]
        if s < 0:
            k.putar(o, 180, (0, -284, -50), 'Z')
        k.geser(o, (s * 19, 0, 0))
    # pelindung laras melayang panjang berrel
    pipa = k.lathe('ris', [(108, 20), (110, 23), (404, 23), (406, 21), (406, 18), (108, 18), (108, 20)], 'pasir', 0, 0, 40, tutup=False)
    al = []
    for a in (45, 135, 225, 315):
        for i in range(9):
            y = 150 + i * 29
            c = k.lathe('c', [(10, 6), (32, 6)], 'pasir', 0, y, 16, 'z', daftar=False)
            k.putar(c, a, (0, y, 0), 'Y')
            al.append(c)
    k.potong(pipa, *al, bevel=0.5)
    for a in (0, 90, 180, 270):
        k.rel('ris%d' % a, 112, 402, 22.8 if a else 19.2 + 4.2, 'pasir', a)
    for a in (90, 270):
        t = k.prof('tutup', tumpul([(140, 27.5), (330, 27.5), (330, 33), (140, 33)], 1.2), 23, 'pasir', 2, 2)
        al = [k.kotak('c', 146 + i * 9.6, 151 + i * 9.6, 32, 36, 17, 'pasir', 0, daftar=False) for i in range(19)]
        k.potong(t, *al, bevel=0.4)
        k.putar(t, a, (0, 0, 0), 'Y')
    k.lathe('laras', [(100, 12), (470, 10.6), (560, 10)], 'baja', 0, 0, 32)
    k.lathe('blok_gas', [(408, 13), (410, 16), (440, 16), (442, 13)], 'baja', 0, 0, 32)
    k.lathe('peredam', [(452, 16), (456, 20), (740, 20), (744, 18), (744, 7), (738, 6)], 'pasir', 0, 0, 44, tutup=False)
    k.lathe('dalam', [(739, 18), (739.5, 4)], 'gelap', 0, 0, 24, tutup=False)
    # kaki lipat terlipat
    k.prof('dudukan_kaki', tumpul([(300, -30), (350, -30), (346, -48), (306, -48)], 4), 30, 'baja', 2, 2)
    for s in (1, -1):
        k.lathe('kaki', [(150, 5), (152, 7.4), (166, 7.4), (168, 5), (250, 5), (252, 7), (330, 7), (332, 5)], 'baja', s * 15, -44, 18)
    k.titik['Moncong'] = (0, 746, 0)
    teropong(k, -92, 250, 28 + 40, r_ob=29, r_tb=17, r_ok=21, mat='pasir', dudukan=(8, 100), cincin='pasir', zrel=28)
    k.titik['TanganKi'] = (0, 250, -34)
    k.titik['TanganKa'] = (0, -50, -70)
    k.tulisan = [('LASKAR ARMORY', 58, -40, 3.0, -1), ('M110 SASS', 58, -46, 3.0, -1), ('CAL 7.62 MM', 58, -52, 3.0, -1), ('US 0426', 58, -58, 3.4, -1), ('SAFE', -30, -18.6, 2.6, -1), ('SEMI', -20, -35, 2.6, -1)]
    return k


def kar98k():
    k = Kit('kar98k')
    k.aktif = 'Badan'
    # popor kayu utuh sampai depan
    s = [(-350, -106, -346, -2, 20.5, 3.0), (-300, -96, -298, 0, 20.5, 2.8), (-230, -80, -228, 2, 20, 2.6), (-180, -70, -176, 2, 19, 2.5), (-150, -66, -146, -4, 18, 2.4), (-124, -64, -118, -13, 17.4, 2.3), (-100, -56, -90, -18, 17, 2.3),
         (-70, -48, -60, -17, 17.4, 2.5), (-36, -44, -30, -12, 18.4, 2.9), (20, -43, 20, -7, 20.5, 3.2), (150, -43, 150, -5, 21, 3.0), (230, -38, 230, -2, 19.5, 2.7), (360, -31, 360, 0, 17.6, 2.5), (510, -25, 510, 0, 15.8, 2.5), (606, -21, 606, 0, 14.6, 2.5), (610, -20, 610, -1, 14, 2.6)]
    k.gagang('popor', s, 'kayu_tua', 44, 0.6)
    k.prof('pelat', tumpul([(-347, 0), (-355, -4), (-360, -108), (-351, -112)], 3), 42, 'krom', 2.4, 2)
    s = [((0, y, zc), (1, 0, 0), (0, 0, 1), hw, hh, 2.4) for (y, zc, hw, hh) in ((334, 6, 15, 11), (340, 6, 16, 12.5), (506, 4, 14, 11), (512, 4, 13, 10))]
    k.loft('atas', s, 'kayu_tua', 36, 0.6)
    for s in (1, -1):
        k.lathe('cakram', [(0, 11), (1.4, 11), (2, 9.6)], 'krom', -262, -42, 28, 'x')
        o = k.kel['Badan'][-1]
        if s < 0:
            k.putar(o, 180, (0, -262, -42), 'Z')
        k.geser(o, (s * 19.4, 0, 0))
    k.prof('celah_tali', tumpul([(-206, -48), (-198, -48), (-198, -18), (-206, -18)], 3), 40.6, 'gelap', 0, 1)
    # gelang laras
    k.prof('gelang_blk', tumpul([(514, -28), (528, -28), (528, 17), (514, 17)], 4), 34, 'krom', 4, 3)
    g = k.prof('gelang_dpn', tumpul([(612, -24), (656, -22), (656, 13), (612, 14)], 5), 31, 'krom', 4, 3)
    c = k.prof('c', tumpul([(628, -10), (642, -10), (642, 4), (628, 4)], 3), 60, 'krom', 0, daftar=False)
    k.potong(g, c, bevel=0.8)
    k.tabung('batang', 640, 700, 3, 'krom', 0, -14, 14, 0.4)
    k.tabung('dalam_gelang', 604, 660, 11, 'baja', 0, 0, 24)
    # laras bertingkat dan receiver
    k.lathe('laras', [(150, 15), (196, 14.6), (200, 12), (340, 10.4), (344, 9), (748, 7.8), (750, 7), (750, 4), (740, 3.8)], 'baja', 0, 0, 36, tutup=False)
    r = k.lathe('receiver', [(-24, 13), (-22, 15), (166, 16), (168, 15)], 'baja', 0, 0, 40)
    c = k.prof('c', [(22, 1), (128, 1), (128, 30), (22, 30)], 60, 'baja', 0, daftar=False)
    k.potong(r, c, bevel=0.6)
    k.prof('jembatan', tumpul([(-22, 8), (22, 8), (22, 19), (-18, 19)], [0, 0, 3, 5]), 27, 'baja', 3, 2)
    k.prof('cincin_atas', tumpul([(128, 8), (168, 8), (168, 18), (132, 18)], [0, 0, 2, 3]), 25, 'baja', 4, 3)
    k.prof('penjepit_peluru', tumpul([(18, 15), (26, 15), (26, 23), (18, 23)], 1.4), 24, 'baja', 1, 2)
    # peluru dalam magasin tetap
    for i, x in enumerate((-4.5, 4.5)):
        k.lathe('peluru', [(34, 5.8), (35, 6), (86, 5.4), (91, 4.3), (97, 4.2)], 'kuningan', x, -6, 18)
    # pisir tangen
    k.prof('pisir_alas', tumpul([(236, 9), (332, 9), (332, 16), (300, 20), (236, 14)], [1, 2, 2, 8, 2]), 17, 'baja', 1.2, 2)
    k.prof('pisir_daun', tumpul([(238, 20), (326, 22), (326, 25), (238, 26)], 1), 11, 'baja', 0.7, 2)
    k.prof('pisir_takik', tumpul([(238, 22), (242, 22), (242, 31), (238, 31)], 0.6), 13, 'baja', 0.5, 1)
    c = k.kotak('c', 230, 250, 28.6, 36, 2.6, 'baja', 0, daftar=False)
    k.potong(k.kel['Badan'][-1], c)
    k.prof('geser', tumpul([(290, 18), (302, 18), (302, 29), (290, 29)], 2), 19, 'baja', 1.2, 2)
    # pejera
    k.lathe('alas_pejera', [(722, 8), (724, 10), (744, 10), (746, 8)], 'baja', 0, 0, 28)
    k.prof('pejera', tumpul([(724, 8), (744, 8), (736, 24), (732, 29.5), (729, 29.5)], [0, 0, 3, 0.6, 0.6]), 3, 'baja', 0.6, 2)
    # pelindung pelatuk
    k.prof('pelindung', tumpul([(-34, -42), (-28, -60), (-12, -71), (18, -70), (32, -58), (38, -44), (33, -44), (27, -56), (16, -66), (-11, -67), (-24, -57.5), (-29, -42)], [0, 8, 10, 10, 8, 0, 0, 7, 9, 9, 7, 0]), 13, 'baja', 1.4, 2)
    k.prof('lantai', tumpul([(34, -42), (126, -42), (126, -47), (34, -47)], 2), 24, 'baja', 1.6, 2)
    k.aktif = 'Pelatuk'
    k.prof('pelatuk', tumpul([(-3, -40), (6, -40), (4, -50), (4, -57), (7.5, -64), (5, -66), (-0.5, -60), (-2.4, -51)], [0, 0, 4, 5, 1.2, 1.2, 5, 5]), 7, 'baja', 1.2, 2)
    k.titik['Pelatuk'] = (0, 2, -40)
    k.aktif = 'Baut'
    k.lathe('baut', [(-22, 8.4), (-21, 9), (124, 9), (126, 8)], 'krom', 0, 2, 28)
    k.lathe('selubung', [(-62, 7), (-60, 10), (-46, 12), (-28, 13), (-23, 12)], 'krom', 0, 2, 28)
    k.lathe('ekor', [(-78, 4), (-76, 6), (-60, 6)], 'krom', 0, 2, 20)
    o = k.prof('pengaman', tumpul([(-52, 12), (-40, 12), (-40, 25), (-52, 25)], 3), 20, 'krom', 2, 2, x=-5)
    o = k.lathe('tangkai', [(6, 6), (12, 5.6), (18, 5.2), (30, 4.6), (34, 5.4), (38, 8.4), (43, 10.2), (48, 10.2), (53, 7.8), (55.5, 4), (56, 0.01)], 'krom', 6, 2, 24, 'x', tutup=False)
    k.putar(o, 44, (0, 6, 2), 'Y')
    k.titik['Baut'] = (0, 6, 2)
    # jepitan lima peluru untuk animasi isi ulang
    k.aktif = 'Magasin'
    k.prof('klip', tumpul([(17, 24), (24, 24), (24, 84), (17, 84)], 1), 13, 'krom', 0.8, 1)
    for i in range(5):
        z = 30 + i * 12
        k.lathe('p', [(20, 5.8), (21, 6), (72, 5.4), (77, 4.3), (83, 4.2)], 'kuningan', 0, z, 16)
        k.lathe('b', [(83, 4), (89, 3.4), (97, 1.8), (100, 0.5)], 'tembaga', 0, z, 16)
    k.titik['Magasin'] = (0, 22, 24)
    k.titik['Moncong'] = (0, 751, 0)
    k.titik['Keluar'] = (10, 70, 14)
    k.titik['Bidik'] = (0, 120, 30.2)
    k.titik['TanganKi'] = (0, 230, -40)
    k.titik['TanganKa'] = (0, -84, -44)
    k.tulisan += [('MOD. 98', 90, -1, 5, -1), ('LK 0426', 148, 3, 4, -1)]
    return k

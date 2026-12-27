# Keluarga AR: M4A1, M16A4, M110. Ukuran mm, pelatuk di y=0, poros laras z=0.
import math
from kit import *


def rangka(k, kaliber=1.0, mag_tinggi=170, tebal_mag=22, lebar_mag=60, mat='anod', lurus=False):
    """Receiver atas dan bawah, gagang, pelatuk, magasin, tuas."""
    k.aktif = 'Badan'
    # --- receiver atas: badan bulat + rel atas
    atas = k.prof('atas', tumpul([(-64, -16), (104, -16), (104, 14), (100, 19), (-58, 19), (-64, 12)], [0, 0, 1, 3, 3, 2]), 35, mat, 3.2, 3, sudut=30)
    # lubang keluar selongsong (kanan)
    c = k.kotak('c', 22, 84, -9, 9.5, 16, mat, 2.0, x=17, daftar=False)
    k.potong(atas, c, bevel=0.5)
    k.rel('rel_atas', -56, 104, 19.2, mat)
    k.prof('pipi_rel', [(-56, 14), (104, 14), (104, 23), (-56, 23)], 17, mat, 0.6)
    # tonjolan penolong baut dan pembelok selongsong
    k.prof('pembelok', tumpul([(6, -8), (21, -8), (21, 13), (13, 11)], [2, 1, 1, 4]), 10, mat, 1.2, 2, x=19.5)
    fa = k.lathe('penolong', [(-26, 5.5), (-25, 6.6), (3, 6.6), (6, 4)], mat, 18, 5.5, 20)
    k.putar(fa, 14, (18, -10, 5.5), 'Z')
    ta = k.lathe('tombol_penolong', [(-36, 5.0), (-35.2, 5.8), (-31, 5.8), (-30, 4.2), (-25, 4.2)], 'baja', 18, 5.5, 20)
    k.putar(ta, 14, (18, -10, 5.5), 'Z')
    # tutup debu terbuka
    td = k.prof('tutup_debu', tumpul([(23, -21.5), (83, -21.5), (83, -11), (23, -11)], 1.5), 1.6, 'baja', 0.4, 1, x=18.6)
    k.prof('tutup_debu2', tumpul([(30, -19), (50, -19), (50, -14), (30, -14)], 1), 1.4, 'baja', 0.5, 1, x=19.6)
    k.prof('tutup_debu3', tumpul([(56, -19), (76, -19), (76, -14), (56, -14)], 1), 1.4, 'baja', 0.5, 1, x=19.6)
    k.tabung('engsel_debu', 20, 87, 1.5, 'baja', 18.2, -10.5, 10, 0.3)
    k.pena('pin_depan', 92, -22, 4.0, 29, 'baja')
    k.pena('pin_belakang', -44, -22, 4.0, 29, 'baja')

    # --- receiver bawah
    bw = k.prof('bawah', tumpul([(-66, -16.4), (104, -16.4), (104, -30), (93, -33), (93.5, -72), (89, -76), (24, -72), (21, -66),
                                 (21, -44), (15, -40), (-22, -40), (-40, -47), (-58, -44), (-66, -34)],
                                [0, 0, 4, 5, 3, 3, 2, 3, 4, 3, 3, 5, 5, 6]), 27, mat, 2.0, 2)
    c = k.prof('c', [(29, -90), (87, -90), (87, -20), (29, -20)], 23.2, mat, 0, daftar=False)
    k.potong(bw, c, bevel=0.5)
    # bibir magwell
    k.prof('bibir', tumpul([(19.5, -70), (94, -74), (93, -78.5), (20, -74.5)], 1.6), 30.5, mat, 1.4, 2)
    ob = k.kel['Badan'][-1]
    c = k.prof('c', [(29, -90), (87, -90), (87, -60), (29, -60)], 23.2, mat, 0, daftar=False)
    k.potong(ob, c, bevel=0.4)
    # pagar magasin (kanan) dan tombol
    k.prof('pagar', tumpul([(14, -38), (30, -38), (30, -22), (14, -22)], 3), 3, mat, 1.0, 2, x=14)
    k.prof('tombol_mag', tumpul([(18, -35.5), (26, -35.5), (26, -26), (18, -26)], 2.2), 3.4, 'baja', 0.6, 2, x=15.4)
    # penahan baut (kiri)
    k.prof('penahan', tumpul([(13, -23), (25, -23), (26, -34), (20, -46), (14, -44), (15, -34)], 2), 3, 'baja', 0.8, 2, x=-15)
    k.prof('penahan2', tumpul([(11, -42), (24, -42), (24, -50), (11, -50)], 2.5), 3.6, 'baja', 0.8, 2, x=-16)
    # pemilih tembak
    k.pena('sumbu_pilih', -28, -27.5, 5.2, 31.5, 'baja')
    pl = k.prof('tuas_pilih', tumpul([(-32, -31.5), (-8, -29.6), (-8, -25.6), (-32, -23.6)], [4, 1.6, 1.6, 4]), 3.4, 'baja', 0.8, 2, x=-16.6)
    k.pena('pin_pelatuk', 4, -28, 2.2, 28, 'baja', 14, 0.3)
    k.pena('pin_palu', -13, -21.5, 2.2, 28, 'baja', 14, 0.3)
    # pelindung pelatuk
    k.prof('pelindung', tumpul([(-20, -41), (-16, -41), (-13, -64), (20, -66), (22, -60), (24, -60), (23, -70), (-15, -68)], [0, 2, 4, 4, 1, 1, 4, 5]), 11, mat, 1.0, 2)
    # gagang pistol
    k.gagang('gagang', [(-20, -38, -56, -44, 13.2, 3.2), (-23.5, -50, -61, -52, 13.4, 3.0), (-28, -64, -66, -62, 14.2, 2.7), (-29.5, -73, -71, -72, 14.8, 2.6),
                        (-38, -90, -79, -86, 15, 2.6), (-44, -107, -87, -103, 15, 2.7), (-51, -124, -94, -119, 15.2, 2.9), (-55, -136, -97, -131, 15.4, 3.2)], 'polimer', 36, 1.6)

    # --- pelatuk
    k.aktif = 'Pelatuk'
    k.prof('pelatuk', tumpul([(-2, -36), (5, -36), (4.6, -44), (6.4, -52), (10.5, -59), (8, -61.5), (2.6, -56), (-0.6, -47)], [0, 0, 4, 4, 1.2, 1.2, 5, 5]), 7, 'baja', 1.2, 2)

    # --- baut (terlihat lewat lubang)
    k.aktif = 'Baut'
    b = k.lathe('pembawa', [(-40, 9), (-39, 12.2), (78, 12.2), (80, 10.6), (84, 10.6)], 'krom', 0, 0, 32)
    k.prof('gerigi', [(24, -6), (52, -6), (52, 3), (24, 3)], 3, 'krom', 0.6, 1, x=11.5)
    c = [k.kotak('c', 26 + i * 4.2, 28 + i * 4.2, -8, 5, 3, 'krom', 0, x=13.5, daftar=False) for i in range(6)]
    k.potong(k.kel['Baut'][-1], *c)
    k.lathe('kepala_baut', [(84, 8.0), (91, 8.0), (91.5, 9.2), (96, 9.2), (96.4, 8.6)], 'krom', 0, 0, 24)

    # --- tuas kokang
    k.aktif = 'Tuas'
    k.prof('tuas_t', tumpul([(-74, 11.5), (-62, 11.5), (-62, 18.5), (-74, 18.5)], 1.6), 38, mat, 1.2, 2)
    k.prof('tuas_kait', tumpul([(-75.5, 11), (-58, 12), (-58, 18), (-75.5, 19)], 2.4), 9, 'baja', 1.0, 2, x=-19)
    k.prof('tuas_batang', [(-64, 13), (60, 13), (60, 17.5), (-64, 17.5)], 9, mat, 0.6, 1)

    # --- magasin
    k.aktif = 'Magasin'
    H = mag_tinggi
    sd0, jr0 = (0, 200000) if lurus else (2, 430)
    d, b_ = busur_mag((58, -24), 0, 0, 62, lebar_mag, 2)
    d2, b2 = busur_mag((58, -86), sd0, jr0, H - 62, lebar_mag, 8)
    pts = d + d2[1:] + (b_ + b2[1:])[::-1]
    k.prof('mag', pts, tebal_mag, 'alu_mag', 2.6, 3)
    # rusuk samping
    for s in (1, -1):
        for off in (-15, 0, 15):
            dd, bb = busur_mag((58 + off, -88), sd0, jr0, H - 74, 5.2, 8)
            r = k.prof('rusuk', dd + bb[::-1], 1.6, 'alu_mag', 0.7, 2, x=s * (tebal_mag / 2 + 0.2))
    dd, bb = busur_mag((58, -86), sd0, jr0, H - 62, lebar_mag, 8)
    ujd, ujb = Vector(dd[-1]), Vector(bb[-1])
    arah = Vector((dd[-1][0] - dd[-2][0], dd[-1][1] - dd[-2][1])).normalized()
    k.prof('alas', tumpul([tuple(ujd + arah * -2 + (ujd - ujb).normalized() * 2.6), tuple(ujd + arah * 3.4 + (ujd - ujb).normalized() * 2.6),
                           tuple(ujb + arah * 3.4 - (ujd - ujb).normalized() * 2.2), tuple(ujb + arah * -2 - (ujd - ujb).normalized() * 2.2)], 1.2), tebal_mag + 3.4, 'baja', 1.0, 2)
    # peluru teratas
    k.lathe('peluru', [(36, 4.8), (36.6, 4.9), (76, 4.6), (81, 3.2), (86, 3.1)], 'kuningan', 4.5, -17.5, 18)
    k.lathe('proyektil', [(86, 2.9), (93, 2.6), (99, 1.5), (102, 0.4)], 'tembaga', 4.5, -17.5, 18)

    k.aktif = 'Badan'
    k.tulisan += [('SAFE', -30, -18.6, 2.6, -1), ('SEMI', -42, -34, 2.6, -1), ('AUTO', -20, -35, 2.6, -1),
                  ('PROPERTY OF', 58, -40, 3.0, -1), ('LASKAR ARMORY', 58, -46, 3.0, -1), ('CAL 5.56 MM', 58, -52, 3.0, -1), ('W270426', 58, -58, 3.4, -1)]
    k.titik['Magasin'] = (0, 58, -60)
    k.titik['Pelatuk'] = (0, 4, -28)
    k.titik['Keluar'] = (19, 52, 2)


def popor_lipat(k, mundur=0):
    """Popor M4 bisa disetel (gaya SOPMOD)."""
    k.aktif = 'Badan'
    k.tabung('pipa', -258, -62, 14.6, 'anod', 0, 0, 32, 1.0)
    k.lathe('mur', [(-72, 16), (-71, 18), (-66, 18), (-65, 16.5)], 'baja', 0, 0, 24)
    k.prof('pelat', tumpul([(-66, -20), (-62.5, -20), (-62.5, 17), (-66, 17)], 1), 30, 'baja', 0.8, 1)
    m = -mundur
    # badan utama
    bd = k.gagang('popor', [(-150 + m, -12, -150 + m, 18, 17, 2.6), (-156 + m, -18, -156 + m, 20, 19.5, 2.8), (-240 + m, -20, -240 + m, 21, 20.5, 3.0), (-322 + m, -24, -322 + m, 22, 21, 3.2)], 'polimer', 36, 1.0)
    # bagian bawah segitiga
    sg = k.prof('segitiga', tumpul([(-168 + m, -14), (-322 + m, -14), (-326 + m, -30), (-318 + m, -118), (-306 + m, -122), (-297 + m, -116), (-216 + m, -46), (-196 + m, -47), (-184 + m, -36), (-170 + m, -30)],
                                   [0, 0, 4, 8, 5, 8, 10, 6, 6, 5]), 24, 'polimer', 4.0, 3)
    c = k.prof('c', tumpul([(-228 + m, -40), (-300 + m, -34), (-306 + m, -46), (-301 + m, -100)], [6, 5, 5, 8]), 60, 'polimer', 0, daftar=False)
    k.potong(sg, c, bevel=1.2, seg=2)
    k.prof('tuas_popor', tumpul([(-176 + m, -24), (-218 + m, -30), (-222 + m, -38), (-214 + m, -44), (-186 + m, -38), (-172 + m, -32)], 3), 13, 'polimer', 1.6, 2)
    k.prof('bantalan', tumpul([(-321 + m, 23), (-332 + m, 21), (-334 + m, -20), (-327 + m, -121), (-316 + m, -122), (-320 + m, -30)], [2, 6, 8, 6, 3, 4]), 40, 'karet', 3.0, 3)
    for i in range(9):
        k.kotak('alur%d' % i, -336 + m + i * 0.0 + max(0, (i - 4)) * 0.9, -326 + m, 12 - i * 13, 14.4 - i * 13, 34, 'karet', 0.8, seg=1)
    k.pena('baut_popor', -248 + m, -30, 4.5, 26, 'baja')


def laras(k, ujung, y_fsb=312, tangga=True, r=8.3, penyembur='a2'):
    k.aktif = 'Badan'
    if tangga:
        k.lathe('laras', [(100, 9.5), (y_fsb + 40, 9.5), (y_fsb + 41, 8.2), (y_fsb + 60, 8.2), (y_fsb + 61, 9.4), (ujung - 26, 9.4), (ujung - 25, 7.6), (ujung, 7.6)], 'baja', 0, 0, 32)
    else:
        k.lathe('laras', [(100, 11), (y_fsb, 10.6), (ujung - 20, 10), (ujung, 9)], 'baja', 0, 0, 32)
    y = ujung
    if penyembur == 'a2':
        k.lathe('ring', [(y - 3, 8.6), (y - 2.6, 9.6), (y + 0.6, 9.6), (y + 1, 8.6)], 'baja', 0, 0, 28)
        o = k.lathe('penyembur', [(y + 1, 9.8), (y + 2, 11), (y + 12, 11), (y + 13, 10.2), (y + 14, 11), (y + 41, 11), (y + 43, 9.6), (y + 43, 6.4), (y + 1, 6.4), (y + 1, 9.8)], 'baja', 0, 0, 36, tutup=False)
        al = []
        for a in (90, 45, 135, 0, 180):
            c = k.kotak('c', y + 17, y + 37, 0, 20, 3.6, 'baja', 1.4, daftar=False)
            k.putar(c, a - 90, (0, 0, 0), 'Y')
            al.append(c)
        k.potong(o, *al, bevel=0.3)
        k.lathe('isi', [(y + 13.8, 6.3), (y + 14.2, 3)], 'gelap', 0, 0, 24, tutup=False)
        k.titik['Moncong'] = (0, y + 44, 0)
    else:
        o = k.lathe('rem', [(y, 10.5), (y + 1, 11.6), (y + 50, 11.6), (y + 52, 10), (y + 52, 5), (y, 5), (y, 10.5)], 'baja', 0, 0, 36, tutup=False)
        al = [k.prof('c', tumpul([(y + 9 + i * 11, -7), (y + 15 + i * 11, -7), (y + 17 + i * 11, 7), (y + 11 + i * 11, 7)], 2), 40, 'baja', 0, daftar=False) for i in range(4)]
        k.potong(o, *al, bevel=0.4)
        k.titik['Moncong'] = (0, y + 53, 0)


def fsb(k, y=312, tinggi=63.5):
    """Dudukan pejera depan segitiga."""
    k.aktif = 'Badan'
    f = k.prof('fsb', tumpul([(y - 20, -13), (y + 26, -13), (y + 26, 12), (y + 14, 22), (y + 10, tinggi - 8), (y + 6, tinggi + 3), (y - 5, tinggi + 3), (y - 8, tinggi - 6), (y - 22, 13)],
                             [3, 3, 3, 8, 3, 4, 4, 3, 5]), 13, 'baja', 1.4, 2)
    c = k.prof('c', tumpul([(y - 13, 16), (y + 8, 18), (y + 3.6, tinggi - 14), (y - 3, tinggi - 14)], [4, 6, 3, 3]), 40, 'baja', 0, daftar=False)
    k.potong(f, c, bevel=0.8, seg=2)
    k.lathe('fsb_gelang1', [(y - 19, 13), (y - 18, 14), (y - 8, 14), (y - 7, 13)], 'baja', 0, 0, 28)
    k.lathe('fsb_gelang2', [(y + 14, 13), (y + 15, 14), (y + 25, 14), (y + 26, 13)], 'baja', 0, 0, 28)
    for s in (1, -1):
        t = k.prof('telinga', tumpul([(y - 5, tinggi - 9), (y + 8, tinggi - 9), (y + 6, tinggi + 6), (y - 4, tinggi + 6)], [1, 1, 5, 5]), 2.6, 'baja', 0.7, 2, x=s * 8.2)
    k.kotak('telinga_d', y - 5, y + 8, tinggi - 11, tinggi - 7, 19, 'baja', 1)
    k.lathe('pejera', [(tinggi - 9, 1.6), (tinggi - 0.5, 1.1), (tinggi, 0.9)], 'baja', 0, y + 1, 12, 'z')
    k.pena('gesper', y + 6, -20, 3, 9, 'baja')


def depan_ris(k, y0=126, y1=292):
    """Pelindung laras berrel empat sisi, seperti M4 RAS."""
    k.aktif = 'Badan'
    k.lathe('mur_laras', [(104, 17), (105, 21), (109, 22.5), (124, 22.5), (126, 20)], 'anod', 0, 0, 40)
    for i in range(20):
        a = i * 18
        c = k.kotak('gig%d' % i, 108.5, 122, 21.6, 23.6, 3.2, 'anod', 0.5, seg=1)
        k.putar(c, a, (0, 0, 0), 'Y')
    n = 8
    pipa = k.lathe('ris', [(y0, 18.5), (y0 + 1, 21.5), (y1 - 1, 21.5), (y1, 18.5), (y1, 16.5), (y0, 16.5), (y0, 18.5)], 'anod', 0, 0, 40, tutup=False)
    al = []
    for a in (45, 135, 225, 315):
        for i in range(7):
            yy = y0 + 17 + i * (y1 - y0 - 34) / 6
            c = k.lathe('c', [(10, 6.2), (30, 6.2)], 'anod', 0, yy, 18, 'z', daftar=False)
            k.putar(c, a, (0, yy, 0), 'Y')
            al.append(c)
    k.potong(pipa, *al, bevel=0.5)
    for a in (0, 90, 180, 270):
        k.rel('ris%d' % a, y0 + 1, y1 - 1, 22.6, 'anod', a)
    k.lathe('tutup_ris', [(y1, 14), (y1 + 0.5, 19), (y1 + 5, 19), (y1 + 6, 12)], 'baja', 0, 0, 32)
    k.lathe('panas', [(y0 + 1, 16.4), (y1 - 1, 16.4)], 'alu', 0, 0, 32, tutup=False)
    # penutup rel karet kiri-kanan (tempat tangan)
    for a, s in ((90, 1), (270, -1), (180, 0)):
        t = k.prof('tutup%d' % a, tumpul([(y0 + 46, 24.0), (y0 + 150, 24.0), (y0 + 150, 31.6), (y0 + 46, 31.6)], 1.2), 24, 'polimer', 2.2, 2)
        k.jadikan(t)
        al = [k.kotak('c', y0 + 52 + i * 9.6, y0 + 57 + i * 9.6, 30.8, 34, 17, 'polimer', 0.0, daftar=False) for i in range(10)]
        k.potong(t, *al, bevel=0.4)
        k.putar(t, a, (0, 0, 0), 'Y')


def bidik_titik(k, y=36, zrel=28):
    """Optik titik merah bergaya tabung."""
    k.aktif = 'Badan'
    zc = zrel + 38
    dd = k.prof('dudukan', tumpul([(y - 26, zrel - 1), (y + 24, zrel - 1), (y + 22, zrel + 12), (y + 16, zc - 14), (y - 18, zc - 14), (y - 24, zrel + 12)], [1, 1, 3, 3, 3, 3]), 24, 'anod', 1.6, 2)
    k.potong(dd, k.lathe('c', [(y - 60, 18.4), (y + 60, 18.4)], 'anod', 0, zc, 40, daftar=False), bevel=0)
    for i in range(6):
        k.pena('lub%d' % i, y - 17 + i * 6.6, zrel + 7, 1.8, 24.6, 'gelap', 12, 0.2)
    k.pena('mur_jepit', y - 2, zrel + 2, 6, 31, 'baja', 16)
    for dy in (-15, 11):
        k.lathe('cincin%d' % dy, [(y + dy - 7, 18.4), (y + dy - 7, 19.5), (y + dy - 6, 21), (y + dy + 6, 21), (y + dy + 7, 19.5), (y + dy + 7, 18.4), (y + dy - 7, 18.4)], 'anod', 0, zc, 40, tutup=False)
    k.lathe('tabung_optik', [(y - 60, 17.6), (y - 60, 20), (y - 58.5, 21), (y - 46, 21), (y - 45, 19.4), (y + 32, 19.4), (y + 34, 22), (y + 58, 22), (y + 60, 21), (y + 60, 18.6), (y + 34, 17.6), (y - 60, 17.6)], 'anod', 0, zc, 48, tutup=False)
    # rumah baterai (kanan atas)
    k.lathe('baterai', [(y - 6, 6.4), (y - 5, 7.4), (y + 28, 7.4), (y + 29, 8.4), (y + 41, 8.4), (y + 42, 7.4)], 'anod', 18.6, zc + 19.6, 24)
    k.lathe('kenop', [(18.4, 9.4), (18.6, 10), (26, 10), (27, 9)], 'anod', y - 4, zc, 28, 'x')
    k.kotak('kenop_gig', y - 13, y + 5, zc - 1, zc + 1, 3, 'anod', 0.4, x=27)
    k.lathe('setel_atas', [(zc + 18, 7), (zc + 24, 7), (zc + 25, 6)], 'anod', 0, y - 4, 24, 'z')
    # kaca
    k.aktif = 'Kaca'
    k.lathe('kaca1', [(y - 52, 17.4), (y - 51.9, 0.0001)], 'kaca', 0, zc, 32, tutup=False)
    k.lathe('kaca2', [(y + 52, 18.2), (y + 52.1, 0.0001)], 'kaca', 0, zc, 32, tutup=False)
    k.aktif = 'Badan'
    k.titik['Bidik'] = (0, y - 60, zc)
    k.titik['TitikMerah'] = (0, y + 40, zc)


def pisir_lipat(k, y=-48, zrel=28):
    """Pisir cadangan terlipat."""
    k.aktif = 'Badan'
    k.prof('pisir_alas', tumpul([(y - 14, zrel - 1), (y + 18, zrel - 1), (y + 18, zrel + 6), (y - 14, zrel + 7)], 1.5), 26, 'baja', 1.0, 2)
    k.prof('pisir_daun', tumpul([(y - 10, zrel + 6), (y + 26, zrel + 6), (y + 26, zrel + 10), (y - 10, zrel + 12)], 1.6), 17, 'baja', 0.9, 2)
    k.pena('pisir_kenop', y - 5, zrel + 6, 6.5, 34, 'baja', 20)


def m4a1():
    k = Kit('m4a1')
    rangka(k)
    popor_lipat(k)
    laras(k, 456)
    fsb(k)
    depan_ris(k)
    bidik_titik(k)
    pisir_lipat(k)
    k.titik['TanganKi'] = (0, 222, -31)
    k.titik['TanganKa'] = (0, -50, -70)
    return k


def m16a4():
    k = Kit('m16a4')
    rangka(k)
    k.aktif = 'Badan'
    k.lathe('mur', [(-72, 16), (-71, 18), (-64, 18), (-63, 16.5)], 'anod', 0, 0, 28)
    k.gagang('popor', [(-70, -24, -70, 17, 14, 2.4), (-84, -26, -84, 18, 15.5, 2.6), (-150, -45, -150, 18.5, 17.5, 2.7), (-250, -77, -250, 19, 19.5, 2.9), (-318, -101, -318, 19, 20.5, 3.2)], 'polimer', 40, 1.0)
    k.prof('bantalan', tumpul([(-317, 20), (-326, 18), (-326, -100), (-317, -103)], 2.5), 41, 'polimer', 2.2, 2)
    for i in range(16):
        k.kotak('gurat%d' % i, -327.4, -320, 13 - i * 7, 15.6 - i * 7, 35, 'polimer', 0.4, seg=1)
    laras(k, 596, y_fsb=412)
    fsb(k, 412)
    k.lathe('mur_laras', [(104, 17), (105, 22), (124, 23), (128, 20)], 'baja', 0, 0, 40)
    # pelindung laras bergerigi
    n = 34
    pr = [(130, 21)]
    for i in range(26):
        y = 134 + i * 9.8
        t = i / 25
        r = 26.5 - 3.6 * t
        pr += [(y, r - 1.7), (y + 2, r), (y + 7, r), (y + 9, r - 1.7)]
    pr += [(390, 20)]
    k.lathe('pelindung_laras', pr, 'polimer', 0, 0, 40, halus=30)
    k.lathe('tutup_depan', [(389, 20), (390, 23.4), (394, 23.4), (395, 12)], 'baja', 0, 0, 32)
    # gagang jinjing dengan pisir
    k.prof('jinjing', tumpul([(-58, 27), (-20, 27), (-6, 46), (60, 46), (76, 27), (96, 27), (84, 40), (70, 56), (-24, 56), (-46, 62), (-60, 56)], [1, 5, 9, 9, 5, 1, 6, 9, 9, 6, 3]), 15, 'anod', 2.2, 3)
    k.prof('jinjing_rel', tumpul([(-58, 26), (96, 26), (96, 31), (-58, 31)], 1.2), 25, 'anod', 1.0, 2)
    for s in (1, -1):
        k.prof('pelindung_pisir', tumpul([(-62, 48), (-34, 48), (-36, 72), (-44, 78), (-58, 74)], [1, 1, 6, 5, 5]), 3, 'anod', 1.0, 2, x=s * 12)
    k.kotak('pisir_dasar', -60, -36, 47, 57, 24, 'anod', 1)
    o = k.prof('pisir', tumpul([(-49, 56), (-46, 56), (-46, 72), (-49, 72)], 0.8), 12, 'baja', 0.6, 2)
    c = k.lathe('c', [(-60, 2.4), (-30, 2.4)], 'baja', 0, 63.5, 16, daftar=False)
    k.potong(o, c)
    k.lathe('kenop_pisir', [(12, 8), (13, 8.6), (18, 8.6), (19, 7.6)], 'baja', -47, 58, 20, 'x')
    k.titik['Bidik'] = (0, -62, 63.5)
    k.titik['TanganKi'] = (0, 230, -25)
    k.titik['TanganKa'] = (0, -50, -70)
    return k

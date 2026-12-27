# Drone latihan: pengintai (4 baling), penyerang (6 baling), bos (4 lengan, 8 baling bersaluran). mm, depan = +y, atas = +z.
# Juga selongsong peluru yang terlontar.
import math
from kit import *


def batang(k, nama, p0, p1, r0, r1, mat, n=16, e=2.0, bevel=0.0, pipih=1.0):
    """Tabung dari titik p0 ke p1."""
    a, b = Vector(p0), Vector(p1)
    d = (b - a).normalized()
    u = d.cross(Vector((0, 0, 1)))
    if u.length < 0.01:
        u = Vector((1, 0, 0))
    u.normalize()
    v = u.cross(d)
    return k.loft(nama, [(a, u, v, r0, r0 * pipih, e), (b, u, v, r1, r1 * pipih, e)], mat, n, bevel)


def baling(k, grup, pusat, R, daun, arah, mat='polimer', lebar=0.115, miring=1.0):
    """Baling-baling dengan puntiran seperti aslinya."""
    k.aktif = grup
    x, y, z = pusat
    k.lathe('hub', [(z - R * .010, R * .075), (z + R * .040, R * .085), (z + R * .062, R * .05), (z + R * .066, 0.01)], mat, x, y, 20, 'z', tutup=False)
    for i in range(daun):
        a = 2 * math.pi * i / daun
        rad = Vector((math.cos(a), math.sin(a), 0))
        tan = Vector((-math.sin(a), math.cos(a), 0)) * arah
        sek = []
        for t, c, tw in ((.05, .45, 24), (.12, .62, 25), (.22, .95, 23), (.38, 1.0, 17), (.60, .84, 12), (.80, .62, 9), (.93, .42, 7), (.985, .24, 6), (1.0, .08, 6)):
            tw = math.radians(tw * miring)
            u = (tan * math.cos(tw) + Vector((0, 0, 1)) * math.sin(tw))
            v = u.cross(rad)
            p = Vector((x, y, z + R * .022 + R * .03 * t * t)) + rad * (R * t) - tan * (R * .02 * math.sin(t * 3))
            sek.append((p, u, v, R * lebar * c, max(.5, R * .011 * (1.15 - t)), 2.0))
        k.loft('daun', sek, mat, 14, 0)
    k.titik[grup] = (x, y, z)


def motor(k, x, y, z0, r, h, mat='baja'):
    k.lathe('motor', [(z0, r * .86), (z0 + 1.5, r), (z0 + h * .28, r), (z0 + h * .32, r * .93), (z0 + h * .40, r * .93), (z0 + h * .44, r), (z0 + h - 2, r), (z0 + h, r * .84), (z0 + h, r * .30), (z0 + h * 1.18, r * .26)], mat, x, y, 28, 'z')
    for i in range(10):
        a = 2 * math.pi * i / 10
        o = k.kotak('sirip', -r * .06, r * .06, z0 + h * .5, z0 + h - 3, 1.6, 'tembaga', 0, x=r)
        k.putar(o, math.degrees(a), (0, 0, 0), 'Z')
        k.geser(o, (x, y, 0))


def kamera(k, y, z, r):
    """Gimbal dan kamera depan."""
    k.aktif = 'Badan'
    k.lathe('dudukan', [(z + r * .9, r * .5), (z + r * 1.5, r * .55)], 'polimer', 0, y, 20, 'z')
    k.aktif = 'Kamera'
    for s in (1, -1):
        k.prof('lengan', tumpul([(y - r * .35, z - r * .3), (y + r * .35, z - r * .3), (y + r * .3, z + r * 1.05), (y - r * .3, z + r * 1.05)], r * .25), r * .22, 'anod', r * .06, 2, x=s * r * 1.12)
    k.prof('atap', tumpul([(y - r * .3, z + r * .9), (y + r * .3, z + r * .9), (y + r * .3, z + r * 1.1), (y - r * .3, z + r * 1.1)], r * .06), r * 2.4, 'anod', r * .06, 2)
    k.prof('kotak', tumpul([(y - r * .9, z - r * .85), (y + r * .7, z - r * .85), (y + r * .85, z + r * .1), (y + r * .7, z + r * .8), (y - r * .9, z + r * .8)], r * .3), r * 1.9, 'polimer', r * .16, 3)
    k.lathe('lensa', [(y + r * .7, r * .62), (y + r * 1.15, r * .62), (y + r * 1.2, r * .56), (y + r * 1.2, r * .46), (y + r * .95, r * .42)], 'baja', 0, z, 32, tutup=False)
    k.lathe('kaca_l', [(y + r * .98, r * .45), (y + r * 1.08, r * .25), (y + r * 1.10, .01)], 'gelap', 0, z, 28, tutup=False)
    k.titik['Kamera'] = (0, y, z + r * .3)


def pengintai():
    k = Kit('pengintai')
    k.aktif = 'Badan'
    X, Z = (1, 0, 0), (0, 0, 1)
    s = [((0, -132, 8), X, Z, 24, 17, 4), ((0, -128, 8), X, Z, 31, 23, 3.6), ((0, -80, 8), X, Z, 38, 29, 3.4), ((0, -10, 8), X, Z, 42, 32, 3.2), ((0, 50, 7), X, Z, 41, 30, 3.0), ((0, 92, 5), X, Z, 35, 24, 2.8), ((0, 116, 3), X, Z, 27, 16, 2.6), ((0, 126, 2), X, Z, 17, 9, 2.4)]
    b = k.loft('badan', s, 'polimer2', 48, 0)
    c = k.prof('c', tumpul([(-140, 30), (-20, 34), (-20, 60), (-140, 60)], 4), 46, 'polimer2', 0, daftar=False)
    k.potong(b, c, bevel=1.0, seg=2)
    k.prof('baterai', tumpul([(-136, 6), (-24, 20), (-24, 36.4), (-60, 38), (-136, 32)], [4, 3, 3, 10, 7]), 44, 'polimer', 3.6, 3)
    for i in range(4):
        k.lathe('lampu%d' % i, [(37.2, 1.7), (38.2, 1.5)], 'putih', -12 + i * 8, -88, 12, 'z')
    for i in range(6):
        for sd in (1, -1):
            k.prof('ventil', tumpul([(-70 + i * 11, 0), (-64 + i * 11, 0), (-60 + i * 11, 18), (-66 + i * 11, 18)], 1.6), 2, 'gelap', .3, 1, x=sd * 41)
    for sd in (1, -1):
        k.lathe('sensor', [(118, 6.5), (124, 6.5), (125, 5)], 'gelap', sd * 14, 9, 20)
        k.prof('sensor_bwh', tumpul([(10, -27), (34, -27), (34, -24), (10, -24)], 1), 10, 'gelap', .6, 1, x=sd * 11)
    # lengan
    for i, (sx, x, y, z, y0, z0) in enumerate(((1, 158, 122, 22, 58, 10), (-1, 158, 122, 22, 58, 10), (1, 150, -118, 12, -62, 2), (-1, 150, -118, 12, -62, 2))):
        k.aktif = 'Badan'
        a, e = Vector((sx * 34, y0, z0)), Vector((sx * x, y, z - 6))
        d = (e - a).normalized()
        u = d.cross(Vector((0, 0, 1))).normalized()
        v = u.cross(d)
        k.loft('lengan', [(a, u, v, 13, 9, 3), (a.lerp(e, .12), u, v, 12.5, 8.6, 3), (a.lerp(e, .3), u, v, 9.6, 6.8, 2.8), (a.lerp(e, .85), u, v, 7.6, 5.6, 2.6), (e, u, v, 9, 6, 2.6)], 'polimer2', 24, .6)
        k.lathe('engsel', [(z0 - 13, 13.5), (z0 - 11, 15.5), (z0 + 11, 15.5), (z0 + 13, 13.5)], 'polimer', sx * 37, y0, 28, 'z')
        k.lathe('kepala', [(z - 14, 12), (z - 12, 14.4), (z, 14.4), (z + 1, 13)], 'polimer2', sx * x, y, 28, 'z')
        k.lathe('kaki', [(z - (56 if y > 0 else 44), 4.0), (z - (54 if y > 0 else 42), 5.6), (z - 13, 8.6)], 'polimer', sx * x, y, 18, 'z')
        k.lathe('lampu', [(z - 17, 4.5), (z - 14, 5.5)], 'merah' if y > 0 else 'putih', sx * (x + 9), y, 14, 'z')
        motor(k, sx * x, y, z + 1, 13.5, 17)
        baling(k, 'Baling%d' % (i + 1), (sx * x, y, z + 21), 116, 2, sx * (1 if y > 0 else -1), lebar=.105)
    k.aktif = 'Badan'
    for sd in (1, -1):
        batang(k, 'antena', (sd * 27, -122, 22), (sd * 42, -146, 92), 2.4, 1.7, 'karet', 12)
    kamera(k, 104, -30, 19)
    k.titik['Tembak'] = (0, 130, -28)
    k.tulisan += [('RQ-7M', -40, 0, 9, -1), ('RQ-7M', -40, 0, 9, 1)]
    return k


def penyerang():
    k = Kit('penyerang')
    k.aktif = 'Badan'
    # pelat karbon segi enam bertumpuk dan kubah
    for z0, z1, r in ((-26, -21, 128), (14, 19, 128)):
        k.lathe('pelat', [(z0, r - 1), (z0 + 1, r), (z1 - 1, r), (z1, r - 1)], 'gelap', 0, 0, 12, 'z', halus=20)
    for i in range(6):
        a = math.radians(i * 60)
        k.lathe('tiang', [(-22, 5), (15, 5)], 'alu', math.cos(a) * 84, math.sin(a) * 84, 14, 'z')
        k.lathe('baut', [(19, 4.6), (22, 4.6), (22.6, 3.8)], 'krom', math.cos(a) * 84, math.sin(a) * 84, 6, 'z')
    X, Y = (1, 0, 0), (0, 1, 0)
    k.loft('kubah', [((0, 0, 19), X, Y, 98, 112, 2.6), ((0, 0, 34), X, Y, 96, 110, 2.6), ((0, -3, 56), X, Y, 84, 97, 2.6), ((0, -6, 74), X, Y, 60, 72, 2.5), ((0, -8, 83), X, Y, 30, 38, 2.4), ((0, -8, 85), X, Y, 8, 10, 2.2)], 'hijau', 48, 0)
    k.prof('elektronik', tumpul([(-70, -20), (70, -20), (70, 13), (-70, 13)], 5), 110, 'polimer', 4, 2)
    k.prof('baterai', tumpul([(-150, -20), (-72, -20), (-72, 34), (-150, 26)], 6), 76, 'pasir', 5, 2)
    for i in (-1, 1):
        k.prof('ikat', tumpul([(-128 + i * 22, -24), (-108 + i * 22, -24), (-108 + i * 22, 37), (-128 + i * 22, 35)], 3), 80, 'kain', 2, 2)
    k.lathe('tiang_gps', [(70, 5), (150, 5)], 'gelap', -40, -40, 16, 'z')
    k.lathe('gps', [(148, 30), (152, 34), (162, 34), (168, 28), (170, 12)], 'polimer', -40, -40, 32, 'z')
    for sd in (1, -1):
        batang(k, 'antena', (sd * 66, -92, 26), (sd * 104, -140, 176), 3.6, 2.6, 'karet', 12)
    # enam lengan
    for i in range(6):
        k.aktif = 'Badan'
        a = math.radians(30 + i * 60)
        d = Vector((math.cos(a), math.sin(a), 0))
        p = d * 520
        batang(k, 'lengan', d * 74 + Vector((0, 0, -4)), p + Vector((0, 0, 12)), 14, 12.5, 'gelap', 22)
        batang(k, 'jepit', d * 108 + Vector((0, 0, -2.5)), d * 150 + Vector((0, 0, -1)), 21, 21, 'baja', 22, 3.4, 1.6)
        batang(k, 'jepit2', d * 158 + Vector((0, 0, -1)), d * 168 + Vector((0, 0, -.6)), 18, 18, 'merah' if i in (1,) else 'baja', 22)
        batang(k, 'kabel', d * 160 + Vector((0, 0, -16)), p * .94 + Vector((0, 0, -3)), 3.2, 3.2, 'karet', 10)
        k.lathe('dudukan_motor', [(-8, 25), (-6, 28), (24, 28), (26, 26)], 'polimer', p.x, p.y, 30, 'z')
        k.lathe('lampu', [(-13, 8), (-8, 10)], 'merah' if d.y > 0 else 'putih', p.x, p.y, 18, 'z')
        motor(k, p.x, p.y, 26, 27, 34)
        baling(k, 'Baling%d' % (i + 1), (p.x, p.y, 68), 205, 2, 1 if i % 2 else -1, 'gelap', .10)
    # kaki pendarat
    k.aktif = 'Badan'
    for sd in (1, -1):
        for y in (-70, 70):
            batang(k, 'kaki', (sd * 74, y * .8, -20), (sd * 176, y, -232), 9, 8, 'gelap', 18)
        batang(k, 'palang', (sd * 178, -190, -236), (sd * 178, 190, -236), 9.5, 9.5, 'gelap', 18)
        for y in (-190, 190):
            batang(k, 'busa', (sd * 178, y - 26, -236), (sd * 178, y + 26, -236), 15, 15, 'karet', 18)
    # muatan bersirip
    k.prof('rak', tumpul([(-76, -52), (76, -52), (76, -26), (-76, -26)], 5), 40, 'baja', 3, 2)
    for y in (-40, 40):
        k.lathe('penjepit', [(y - 8, 37), (y + 8, 37)], 'baja', 0, -92, 28)
    k.lathe('muatan', [(-150, 9), (-146, 12), (-104, 13), (-84, 24), (-52, 34), (0, 36), (56, 34), (92, 24), (112, 13), (118, 10), (132, 10), (136, 7)], 'hijau', 0, -92, 32)
    k.lathe('pita', [(38, 35.6), (50, 34.9)], 'pasir', 0, -92, 32, tutup=False)
    for i in range(6):
        o = k.prof('sirip', tumpul([(-150, -92 + 10), (-108, -92 + 10), (-122, -92 + 38), (-150, -92 + 38)], 3), 2.4, 'hijau', .6, 1)
        k.putar(o, i * 60, (0, 0, -92), 'Y')
    kamera(k, 128, -62, 30)
    k.titik['Tembak'] = (0, 160, -60)
    k.tulisan += [('AX-12', -110, 2, 14, -1), ('AX-12', -110, 2, 14, 1)]
    return k


def bos():
    k = Kit('bos')
    k.aktif = 'Badan'
    X, Z = (1, 0, 0), (0, 0, 1)
    # badan lapis baja bersegi
    b = k.prof('badan', tumpul([(-520, 10), (-470, -70), (-180, -112), (260, -112), (430, -72), (560, -20), (572, 4), (470, 52), (250, 118), (-60, 140), (-360, 112), (-500, 60)], 14, 3), 300, 'hijau', 52, 2, sudut=25)
    for sd in (1, -1):
        k.prof('pelat_sisi', tumpul([(-300, -60), (180, -70), (250, -20), (200, 56), (-240, 66), (-320, 20)], 12, 3), 26, 'hijau', 8, 2, x=sd * 150)
        for y, z in ((-270, -36), (-250, 40), (170, -46), (184, 34), (-40, -52), (-40, 48)):
            k.sekrup('baut', y, z, 8, sd, sd * 163 * sd, bentuk='hex') if False else k.lathe('baut', [(163, 9), (167, 9), (168.4, 7.6)] if sd > 0 else [(-163, 9), (-167, 9), (-168.4, 7.6)], 'baja', y, z, 6, 'x')
        for i in range(7):
            k.prof('kisi', tumpul([(-440 + i * 17, 4), (-431 + i * 17, 4), (-421 + i * 17, 46), (-430 + i * 17, 46)], 3), 10, 'gelap', .8, 1, x=sd * 146)
    k.prof('punggung', tumpul([(-330, 118), (90, 130), (60, 172), (-60, 186), (-290, 166)], 14, 3), 130, 'hijau', 20, 2)
    for i in range(6):
        k.prof('ventil', tumpul([(-270 + i * 34, 172), (-250 + i * 34, 173), (-256 + i * 34, 190), (-276 + i * 34, 189)], 3), 86, 'gelap', 2, 1)
    k.lathe('antena1', [(180, 7), (186, 5), (330, 3), (332, 1.5)], 'karet', 40, -240, 14, 'z')
    k.lathe('antena2', [(180, 7), (186, 5), (290, 3), (292, 1.5)], 'karet', -40, -240, 14, 'z')
    k.lathe('kubah_radar', [(170, 46), (184, 48), (204, 42), (218, 26), (223, 6)], 'polimer', 0, 0, 36, 'z')
    # sensor hidung
    for sd in (1, -1):
        k.lathe('mata', [(480, 26), (516, 26), (522, 22), (522, 17), (508, 15)], 'baja', sd * 62, 12, 32, tutup=False)
        k.lathe('mata_kaca', [(510, 17), (515, 8), (516, .01)], 'merah', sd * 62, 12, 28, tutup=False)
    # empat lengan, tiap ujung dua baling dalam cincin
    n = 1
    for sx in (1, -1):
        for y, y0 in ((430, 180), (-430, -200)):
            k.aktif = 'Badan'
            cx = sx * 520
            batang(k, 'lengan', (sx * 130, y0, 30), (cx, y, 30), 46, 34, 'hijau', 20, 3.4, 5, .62)
            batang(k, 'lengan2', (sx * 130, y0 - 60 * (1 if y > 0 else -1), -10), (cx, y, 14), 14, 14, 'baja', 16)
            R = 236
            k.lathe('cincin', [(-44, R + 12), (-46, R + 16), (-20, R + 30), (30, R + 34), (62, R + 26), (72, R + 14), (66, R + 6), (40, R + 4), (-44, R + 6), (-44, R + 12)], 'hijau', cx, y, 56, 'z', tutup=False, halus=50)
            k.lathe('garis', [(4, R + 32.6), (20, R + 34.2)], 'pasir', cx, y, 56, 'z', tutup=False)
            for i in range(3):
                a = math.radians(i * 120 + 90)
                batang(k, 'ruji', (cx, y, -34), (cx + math.cos(a) * (R + 10), y + math.sin(a) * (R + 10), -34), 11, 9, 'baja', 14, 2, 0, .6)
            k.lathe('poros', [(-52, 26), (-48, 32), (56, 32), (60, 28)], 'baja', cx, y, 30, 'z')
            baling(k, 'Baling%d' % n, (cx, y, 60), R - 6, 5, sx, 'gelap', .13, 1.3)
            baling(k, 'Baling%d' % (n + 4), (cx, y, -22), R - 6, 5, -sx, 'gelap', .13, 1.3)
            n += 1
    # meriam putar di perut
    k.aktif = 'Badan'
    k.lathe('dudukan_meriam', [(-150, 62), (-146, 70), (-116, 78), (-104, 78)], 'baja', 0, 180, 36, 'z')
    k.aktif = 'Meriam'
    k.prof('rumah', tumpul([(60, -236), (270, -236), (290, -216), (290, -170), (240, -146), (90, -146), (50, -176)], 10, 3), 104, 'baja', 10, 2)
    for i in range(6):
        a = math.radians(i * 60)
        x, z = math.cos(a) * 24, -192 + math.sin(a) * 24
        k.lathe('laras', [(280, 11), (560, 9.5), (562, 8), (562, 5.6), (540, 5)], 'baja', x, z, 16, tutup=False)
    for y in (330, 440, 545):
        k.lathe('cakram', [(y, 38), (y + 2, 40), (y + 12, 40), (y + 14, 38)], 'baja', 0, -192, 32)
    for sd in (1, -1):
        k.prof('kotak_peluru', tumpul([(80, -226), (210, -226), (210, -154), (80, -154)], 8), 62, 'hijau', 6, 2, x=sd * 84)
    k.titik['Meriam'] = (0, 180, -170)
    k.titik['Tembak'] = (0, 566, -192)
    # roket di samping
    k.aktif = 'Badan'
    for sd in (1, -1):
        k.prof('sayap', tumpul([(-120, -30), (110, -30), (80, -12), (-110, -12)], 5), 150, 'hijau', 5, 2, x=sd * 220)
        k.lathe('tabung_roket', [(-150, 50), (-146, 56), (156, 56), (160, 52)], 'hijau', sd * 262, -84, 36)
        for i in range(7):
            a = math.radians(i * 60)
            r = 0 if i == 6 else 32
            x, z = sd * 262 + math.cos(a) * r, -84 + math.sin(a) * r
            k.lathe('lubang', [(160.4, 13), (161.4, 13)], 'gelap', x, z, 20)
            k.lathe('roket', [(161, 9), (166, 8), (176, 3), (177, .5)], 'pasir', x, z, 16)
    k.titik['Roket'] = (0, 180, -84)
    for sd in (1, -1):
        batang(k, 'skid1', (sd * 110, 200, -100), (sd * 210, 230, -290), 14, 12, 'baja', 16)
        batang(k, 'skid2', (sd * 110, -240, -100), (sd * 210, -260, -290), 14, 12, 'baja', 16)
        batang(k, 'skid3', (sd * 212, -340, -294), (sd * 212, 320, -294), 15, 15, 'baja', 18)
    k.tulisan += [('HX-1 GARUDA', -40, -18, 34, -1), ('HX-1 GARUDA', -40, -18, 34, 1), ('AWAS BALING-BALING', -40, 30, 14, -1), ('AWAS BALING-BALING', -40, 30, 14, 1)]
    return k


# ---------- selongsong: dasar di y=0, menghadap +y ----------
def selongsong():
    """Lima selongsong berjajar dalam satu berkas: 556, 762, 338, pistol, 12ga. Dipakai sebagai node terpisah."""
    k = Kit('selongsong')

    def kuningan(grup, x, rr, rb, L, bahu=None, leher=None, mat='kuningan'):
        k.aktif = grup
        pr = [(0, rr - .3), (.3, rr), (1.1, rr), (1.4, rr * .84), (2.2, rr * .84), (3.2, rb)]
        if bahu:
            pr += [(bahu, rb * .965), (bahu + (rb - leher) * 1.6, leher), (L - .2, leher), (L, leher - .2), (L, leher - .45), (L - 9, leher - .5)]
        else:
            pr += [(L - .2, rb * .99), (L, rb * .97), (L, rb * .97 - .4), (L - 9, rb * .9)]
        k.lathe('s', pr, mat, x, 0, 20, tutup=False)
        k.lathe('dasar', [(-.02, .01), (0, rr - .3)], mat, x, 0, 20, tutup=False)
        k.lathe('primer', [(-.05, .01), (-.04, 2.1), (.1, 2.2)], 'tembaga', x, 0, 14, tutup=False)
        k.lathe('dalam', [(L - 9, .01), (L - 8.9, rb * .9)], 'gelap', x, 0, 14, tutup=False)
        k.titik[grup] = (x, L * .45, 0)
    kuningan('S556', 0, 4.8, 4.75, 45, 36, 3.2)
    kuningan('S762', 30, 5.9, 5.85, 51, 40, 4.3)
    kuningan('S338', 60, 7.4, 7.35, 69, 55, 4.7)
    kuningan('Spistol', 90, 5.3, 5.2, 24)
    k.aktif = 'S12'
    k.lathe('d', [(0, 11), (.4, 11.2), (1.6, 11.2), (2, 10.4), (16, 10.35)], 'kuningan', 120, 0, 24, tutup=False)
    k.lathe('d2', [(-.02, .01), (0, 11)], 'kuningan', 120, 0, 24, tutup=False)
    k.lathe('b', [(16, 10), (66, 10), (68, 9.4), (66, 8.6), (30, 8.6)], 'merah', 120, 0, 24, tutup=False)
    k.lathe('i', [(30, .01), (30.2, 8.8)], 'gelap', 120, 0, 16, tutup=False)
    k.titik['S12'] = (120, 30, 0)
    return k

# Lambang dan tulisan LASKAR AR, digambar dari angka (tanpa huruf jadi).
# py -3 merek.py  ->  hasil\*.svg, hasil\*.png, dan bentuk untuk Android dan Blender
import os, json
import numpy as np
from shapely.geometry import Polygon, box, MultiPolygon
from shapely.ops import unary_union
from shapely import affinity
from PIL import Image, ImageDraw

DI = os.path.dirname(os.path.abspath(__file__))
KE = os.path.join(DI, 'hasil')
os.makedirs(KE, exist_ok=True)
TULANG, KUNING, ARANG = (236, 232, 222), (236, 163, 55), (11, 13, 12)


def P(*t):
    return Polygon(t)


def potong(g, *seg):
    for s in seg:
        g = g.difference(P(*s))
    return g


# ---------- huruf, tinggi 100, tebal 25, sudut dipotong 45 derajat ----------
def huruf_L():
    return P((0, 0), (25, 0), (25, 75), (72, 75), (62, 100), (0, 100)), 72


def huruf_A():
    g = P((0, 100), (32, 0), (62, 0), (94, 100), (66, 100), (47, 37), (28, 100))
    return g, 94


def huruf_S():
    g = unary_union([box(0, 0, 74, 24), box(0, 0, 25, 62), box(0, 38, 74, 62), box(49, 38, 74, 100), box(0, 76, 74, 100)])
    c = 13
    return potong(g, ((0, 0), (c, 0), (0, c)), ((0, 62), (c, 62), (0, 62 - c)), ((74, 38), (74 - c, 38), (74, 38 + c)), ((74, 100), (74 - c, 100), (74, 100 - c)),
                  ((74, 0), (74, 24), (64, 24)), ((0, 100), (0, 76), (10, 76))), 74


def huruf_K():
    return unary_union([box(0, 0, 25, 100), P((20, 50), (53, 0), (84, 0), (51, 50), (86, 100), (55, 100))]), 86


def huruf_R():
    c = 13
    g = unary_union([box(0, 0, 25, 100), box(0, 0, 76, 24), box(51, 0, 76, 64), box(0, 40, 76, 64), P((36, 60), (64, 60), (80, 100), (51, 100))])
    return potong(g, ((76, 0), (76 - c, 0), (76, c)), ((76, 64), (76 - c, 64), (76, 64 - c))), 80


def tulis(s, rapat):
    """rapat: jarak antar huruf, satu angka tiap celah."""
    x, h = 0.0, []
    for i, k in enumerate(s):
        g, l = globals()['huruf_' + k]()
        h.append(affinity.translate(g, x, 0))
        x += l + (rapat[i] if i < len(rapat) else 0)
    return unary_union(h), x


LASKAR, LEBAR = tulis('LASKAR', (5, 6, 9, 6, 9))
AR, LEBAR_AR = tulis('AR', (6,))


# ---------- lambang: huruf L sebagai sudut bingkai bidik, siku penutup, dan pangkat di tengah ----------
def lambang():
    """Kotak 0..100. Kembali: (huruf L, siku, pangkat)."""
    L = P((0, 0), (23, 0), (23, 77), (78, 77), (55, 100), (0, 100))
    L = potong(L, ((0, 0), (23, 0), (0, 23)))
    S = P((52, 0), (100, 0), (100, 48), (88, 60), (88, 12), (40, 12))
    # pangkat (juga huruf A tanpa palang) menunjuk ke atas
    k = P((55.5, 24), (80, 63), (62.5, 63), (55.5, 51.5), (48.5, 63), (31, 63))
    return L, S, k


huruf_lambang, SIKU, PANGKAT = lambang()
PUTIH = unary_union([huruf_lambang, SIKU])


# ---------- gambar ----------
def cincin(g):
    g = g if isinstance(g, MultiPolygon) else MultiPolygon([g])
    for p in g.geoms:
        yield list(p.exterior.coords)[:-1], [list(i.coords)[:-1] for i in p.interiors]


def raster(isi, w, h, latar=None, lebih=4):
    """isi: [(bentuk, warna rgb)] dalam titik gambar."""
    im = Image.new('RGBA', (w * lebih, h * lebih), (latar + (255,)) if latar else (0, 0, 0, 0))
    for g, w_ in isi:
        m = Image.new('L', im.size, 0)
        d = ImageDraw.Draw(m)
        for luar, dalam in cincin(affinity.scale(g, lebih, lebih, origin=(0, 0))):
            d.polygon(luar, fill=255)
            for x in dalam:
                d.polygon(x, fill=0)
        im.paste(Image.new('RGBA', im.size, w_ + (255,)), (0, 0), m)
    if not latar:                                   # tepi tanpa pinggiran hitam
        a = np.array(im)
        a[a[..., 3] == 0, :3] = isi[0][1]
        im = Image.fromarray(a)
    return im.resize((w, h), Image.LANCZOS)


def di(g, x, y, s):
    return affinity.translate(affinity.scale(g, s, s, origin=(0, 0)), x, y)


def jalur(g):
    h = []
    for luar, dalam in cincin(g):
        for r in [luar] + dalam:
            h.append('M' + 'L'.join('%.2f,%.2f' % (x, y) for x, y in r) + 'Z')
    return ''.join(h)


def svg(nama, isi, w, h):
    b = ''.join('<path fill="#%02X%02X%02X" fill-rule="evenodd" d="%s"/>' % (*c, jalur(g)) for g, c in isi)
    open(os.path.join(KE, nama), 'w', encoding='utf-8', newline='\n').write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %g %g">%s</svg>\n' % (w, h, b))


def kunci_mendatar(x=0, y=0, s=1.0, lambang_=True, putih=TULANG, gelap=ARANG):
    """Lambang + LASKAR + tanda AR dalam satu baris; tinggi huruf 100 satuan."""
    isi, px = [], x
    if lambang_:
        isi += [(di(PUTIH, px, y, s), putih), (di(PANGKAT, px, y, s), KUNING)]
        px += 134 * s
    isi.append((di(LASKAR, px, y, s), putih))
    px += (LEBAR + 22) * s
    k = 0.62
    l = LEBAR_AR * k + 36
    plat = P((14, 0), (l, 0), (l, 86), (l - 14, 100), (0, 100), (0, 14))
    huruf = affinity.translate(affinity.scale(AR, k, k, origin=(0, 0)), 18, 19)
    isi.append((di(plat.difference(huruf), px, y, s), KUNING))
    return isi, px + l * s


if __name__ == '__main__':
    # lembar contoh
    W, H = 1600, 900
    isi, w = kunci_mendatar(90, 90, 1.5)
    isi += [(di(PUTIH, 90, 360, 4.2), TULANG), (di(PANGKAT, 90, 360, 4.2), KUNING)]
    x = 620
    for s in (1.9, 0.96, 0.48, 0.24):
        isi += [(di(PUTIH, x, 360, s), TULANG), (di(PANGKAT, x, 360, s), KUNING)]
        x += 100 * s + 50
    i2, _ = kunci_mendatar(620, 640, 0.55)
    i3, _ = kunci_mendatar(620, 740, 0.28)
    raster(isi + i2 + i3, W, H, ARANG, 2).save(os.path.join(KE, 'contoh.png'))
    svg('lambang.svg', [(PUTIH, TULANG), (PANGKAT, KUNING)], 100, 100)
    k, w = kunci_mendatar()
    svg('logo.svg', k, w, 100)
    json.dump({'putih': [r for r in cincin(PUTIH)], 'pangkat': [r for r in cincin(PANGKAT)], 'jalur_putih': jalur(PUTIH), 'jalur_pangkat': jalur(PANGKAT)}, open(os.path.join(KE, 'lambang.json'), 'w'))
    # untuk permainan
    G = os.path.join(DI, '..', 'game', 'aset', 'gambar')
    s = 1.9
    k, w = kunci_mendatar(4, 4, s, False)
    raster(k, int(w) + 5, int(100 * s) + 8).save(os.path.join(G, 'logo.png'))
    raster([(di(PUTIH, 4, 4, 2.48), TULANG), (di(PANGKAT, 4, 4, 2.48), KUNING)], 256, 256).save(os.path.join(G, 'lambang.png'))
    s = 3.12
    for nama, g, w_ in (('l', huruf_lambang, TULANG), ('siku', SIKU, TULANG), ('pangkat', PANGKAT, KUNING)):
        raster([(di(g, 4, 4, s), w_)], 320, 320).save(os.path.join(G, 'lambang_%s.png' % nama))
    # vektor untuk layar buka dan ikon bertema Android (kanvas 108, bagian aman di tengah)
    A = os.path.join(DI, '..', 'aplikasi', 'app', 'src', 'main', 'res', 'drawable')
    for nama, u, w1, w2 in (('lambang', 46, '#%02X%02X%02X' % TULANG, '#%02X%02X%02X' % KUNING), ('ikon_polos', 44, '#FFFFFFFF', '#FFFFFFFF')):
        k = u / 100
        t = 54 - u / 2
        b = ''.join('    <path android:fillColor="%s" android:pathData="%s" />\n' % (c, jalur(di(g, t, t, k))) for g, c in ((PUTIH, w1), (PANGKAT, w2)))
        open(os.path.join(A, nama + '.xml'), 'w', encoding='utf-8', newline='\n').write(
            '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">\n%s</vector>\n' % b)
    print('logo', w)

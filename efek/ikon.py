# Ikon tombol (putih, latar tembus pandang) dan studio cahaya untuk menu. py -3 ikon.py
import numpy as np, os, math
from PIL import Image, ImageDraw, ImageFilter
DI = os.path.dirname(os.path.abspath(__file__))
G = os.path.join(DI, '..', 'game', 'aset', 'gambar')
E = os.path.join(DI, '..', 'game', 'aset', 'efek')
os.makedirs(G, exist_ok=True)
S, K = 128, 8
Z = S * K


def baru():
    im = Image.new('L', (Z, Z), 0)
    return im, ImageDraw.Draw(im)


def simpan(im, n):
    a = im.resize((S, S), Image.LANCZOS)
    w = Image.new('RGBA', (S, S), (255, 255, 255, 0))
    w.putalpha(a)
    w.save(os.path.join(G, 'ikon_%s.png' % n))


def P(*x):
    return [(a * K, b * K) for a, b in x]


# peluru: tiga butir miring
im, d = baru()
for i, ox in enumerate((-30, 0, 30)):
    x = 64 + ox
    d.rounded_rectangle([(x - 9) * K, 56 * K, (x + 9) * K, 98 * K], 2 * K, 255)
    d.rectangle([(x - 11) * K, 101 * K, (x + 11) * K, 107 * K], 255)
    d.pieslice([(x - 9) * K, 22 * K, (x + 9) * K, 86 * K], 180, 360, 255)
    d.rectangle([(x - 9) * K, 60 * K, (x + 9) * K, 63 * K], 0)
simpan(im, 'tembak')
# bidik
im, d = baru()
d.ellipse([26 * K, 26 * K, 102 * K, 102 * K], outline=255, width=7 * K)
for a in range(4):
    c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][a]
    d.line([(64 + c * 22) * K, (64 + s * 22) * K, (64 + c * 54) * K, (64 + s * 54) * K], 255, 7 * K)
d.ellipse([59 * K, 59 * K, 69 * K, 69 * K], 255)
simpan(im, 'bidik')
# isi ulang: magasin dan panah
im, d = baru()
d.polygon(P((50, 20), (80, 20), (84, 62), (94, 104), (64, 110), (54, 66)), 255)
for y in (36, 50, 64):
    d.line(P((60, y), (76, y)), 0, 4 * K)
d.line(P((24, 100), (24, 44)), 255, 8 * K)
d.polygon(P((24, 22), (8, 48), (40, 48)), 255)
simpan(im, 'isi')
# obat
im, d = baru()
d.rounded_rectangle([18 * K, 36 * K, 110 * K, 106 * K], 10 * K, 255)
d.rounded_rectangle([46 * K, 20 * K, 82 * K, 44 * K], 7 * K, outline=255, width=7 * K)
d.rectangle([57 * K, 50 * K, 71 * K, 92 * K], 0)
d.rectangle([43 * K, 64 * K, 85 * K, 78 * K], 0)
simpan(im, 'obat')
# jeda
im, d = baru()
d.rounded_rectangle([34 * K, 26 * K, 54 * K, 102 * K], 4 * K, 255)
d.rounded_rectangle([74 * K, 26 * K, 94 * K, 102 * K], 4 * K, 255)
simpan(im, 'jeda')
# granat
im, d = baru()
d.ellipse([28 * K, 44 * K, 96 * K, 114 * K], 255)
d.rectangle([50 * K, 28 * K, 74 * K, 48 * K], 255)
d.rectangle([46 * K, 49 * K, 78 * K, 52 * K], 0)
d.line(P((60, 24), (84, 20), (98, 40), (106, 78)), 255, 8 * K, joint='curve')
d.ellipse([26 * K, 14 * K, 52 * K, 40 * K], outline=255, width=5 * K)
d.line(P((30, 78), (94, 78)), 0, 4 * K)
simpan(im, 'granat')
# kilat
im, d = baru()
d.rounded_rectangle([30 * K, 40 * K, 74 * K, 116 * K], 5 * K, 255)
d.rectangle([42 * K, 24 * K, 62 * K, 42 * K], 255)
for y in (56, 74, 92):
    for x in (42, 62):
        d.ellipse([(x - 6) * K, (y - 6) * K, (x + 6) * K, (y + 6) * K], 0)
for a in range(-3, 4):
    t = math.radians(-45 + a * 27)
    d.line([(88 + math.cos(t) * 12) * K, (36 + math.sin(t) * 12) * K, (88 + math.cos(t) * 32) * K, (36 + math.sin(t) * 32) * K], 255, 6 * K)
simpan(im, 'kilat')
# asap
im, d = baru()
d.rounded_rectangle([20 * K, 56 * K, 64 * K, 116 * K], 5 * K, 255)
d.rectangle([32 * K, 42 * K, 52 * K, 58 * K], 255)
d.rectangle([20 * K, 72 * K, 64 * K, 77 * K], 0)
for x, y, r in ((68, 40, 15), (88, 30, 19), (106, 46, 15), (90, 54, 18), (72, 24, 11)):
    d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], 255)
simpan(im, 'asap')

# studio gelap dengan lampu kotak lembut untuk menu
W, H = 1024, 512
u, v = np.meshgrid((np.arange(W) + .5) / W * 2 * np.pi - np.pi, (np.arange(H) + .5) / H * np.pi)
D = np.stack([np.sin(u) * np.sin(v), np.cos(v), -np.cos(u) * np.sin(v)], -1)
im = np.zeros((H, W, 3))
im += (0.035 + 0.05 * np.clip(D[..., 1] * .5 + .5, 0, 1))[..., None] * np.array([.92, 1.0, .97])


def lampu(arah, atas, lb, tg, warna, halus=.06):
    a = np.array(arah, float)
    a /= np.linalg.norm(a)
    r = np.cross(atas, a)
    r /= np.linalg.norm(r)
    t = np.cross(a, r)
    k = D @ a
    x, y = (D @ r) / np.maximum(k, 1e-3), (D @ t) / np.maximum(k, 1e-3)
    m = np.clip((lb - np.abs(x)) / halus, 0, 1) * np.clip((tg - np.abs(y)) / halus, 0, 1) * (k > .05)
    return m[..., None] * np.array(warna)


im += lampu((-.5, 1.0, .35), (0, 0, 1), .75, .40, (1.0, .97, .92))
im += lampu((1.0, .25, .25), (0, 1, 0), .16, .9, (.95, .62, .28))
im += lampu((-1.0, .1, -.35), (0, 1, 0), .22, .8, (.42, .55, .68))
im += lampu((.2, .15, 1.0), (0, 1, 0), .5, .12, (.35, .36, .36))
Image.fromarray((np.clip(im, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).save(os.path.join(E, 'studio.png'))
# cakram baling-baling yang berputar cepat
n = 256
lin = (np.arange(n) + .5) / n * 2 - 1
X, Y = np.meshgrid(lin, lin)
R, A = np.hypot(X, Y), np.arctan2(Y, X)
a = np.clip((1 - R) / .03, 0, 1) * np.clip((R - .10) / .05, 0, 1)
a *= .16 + .16 * np.cos(A * 2) ** 8 + .10 * np.clip((R - .86) / .1, 0, 1)
im = np.zeros((n, n, 4))
im[..., :3] = .10
im[..., 3] = a
Image.fromarray((im * 255).astype(np.uint8), 'RGBA').save(os.path.join(E, 'cakram.png'))
print('ok')

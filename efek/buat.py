# Gambar efek dibuat dari nol: ledakan dan asap dihitung sebagai awan 3D lalu dipotret per bingkai.
# py -3 buat.py [nama]
import numpy as np, os, sys, time
from PIL import Image
from scipy.ndimage import map_coordinates, gaussian_filter, zoom
DI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(DI, '..', 'game', 'aset', 'efek')
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(4)
N = 96


def derau3(bibit, okt=5, dasar=4):
    r = np.random.default_rng(bibit)
    v = np.zeros((N, N, N), np.float32)
    a, tot = 1.0, 0
    for o in range(okt):
        k = dasar * 2 ** o
        if k > N:
            break
        g = r.random((k, k, k)).astype(np.float32)
        g = np.pad(g, ((1, 2),) * 3, mode='wrap')
        z = (np.arange(N) / N * k + 1)
        zz = np.meshgrid(z, z, z, indexing='ij')
        v += a * map_coordinates(g, zz, order=3 if k < 40 else 1, mode='nearest')
        tot += a
        a *= .56
    v /= tot
    return (v - v.min()) / (v.max() - v.min())


print('derau', flush=True)
D1, D2, D3 = derau3(1), derau3(2), derau3(3, 3, 3)


def ambil(v, x, y, z):
    return map_coordinates(v, [np.mod(x, 1) * N, np.mod(y, 1) * N, np.mod(z, 1) * N], order=1, mode='grid-wrap')


def halus(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def pijar(T):
    """Warna api menurut suhu 0..1.4 (linier)."""
    T = np.clip(T, 0, 1.6)
    return np.stack([np.clip(T * 2.6, 0, None) ** 1.7, np.clip(T * 1.75 - .16, 0, None) ** 2.2, np.clip(T * 1.35 - .52, 0, None) ** 2.6], -1)


def kotak_tepi(im, m=4):
    h, w = im.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    e = np.minimum.reduce([x, y, w - 1 - x, h - 1 - y]) / m
    im[..., 3] *= np.clip(e, 0, 1)
    return im


def srgb(c):
    return np.clip(c, 0, 1) ** (1 / 2.2)


def simpan(nama, frames, kol):
    h, w = frames[0].shape[:2]
    br = (len(frames) + kol - 1) // kol
    a = np.zeros((br * h, kol * w, 4), np.float32)
    for i, f in enumerate(frames):
        a[(i // kol) * h:(i // kol + 1) * h, (i % kol) * w:(i % kol + 1) * w] = f
    # warna menyebar ke luar supaya tepi tidak gelap
    c, al = a[..., :3], a[..., 3:]
    b = np.dstack([gaussian_filter(c[..., i] * al[..., 0], 6) for i in range(3)]) / (gaussian_filter(al[..., 0], 6)[..., None] + 1e-4)
    c = np.where(al > .02, c, np.clip(b, 0, 1))
    Image.fromarray((np.dstack([c, al]) * 255 + .5).clip(0, 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT, nama + '.png'), optimize=True)
    print(nama, a.shape, round(os.path.getsize(os.path.join(OUT, nama + '.png')) / 1e6, 2), 'MB', flush=True)


def ledakan(S=192, F=64, L=44):
    lin = (np.arange(S) + .5) / S * 2 - 1
    X, Y = np.meshgrid(lin, -lin)
    X, Y = X.astype(np.float32), Y.astype(np.float32)
    zs = np.linspace(-1, 1, L).astype(np.float32)
    dz = 2 / L
    keluar = []
    for f in range(F):
        t = f / (F - 1)
        rad = .16 + .60 * (1 - np.exp(-5.2 * t)) + .08 * t
        cy = -.10 + .26 * t
        T = np.ones((S, S), np.float32)
        C = np.zeros((S, S, 3), np.float32)
        for z in zs:
            def rapat(px, py, pz):
                qx, qy, qz = px / rad, (py - cy) / rad, pz / rad
                w = ambil(D3, qx * .22 + .5, qy * .22 + .3 - t * .10, qz * .22 + .1) - .5
                k = .36
                a = ambil(D1, qx * k + .5 + w * .16, qy * k - t * .16 + w * .16, qz * k + .2 - w * .16)
                d = np.sqrt(qx * qx + qy * qy * 1.05 + qz * qz)
                r = halus(.30, .0, d - .72 + (.5 - a) * 1.55)
                return r, a, d
            zt = np.full_like(X, z)
            r, a, d = rapat(X, Y, zt)
            m = r > .004
            if not m.any():
                continue
            r *= (1 - halus(.45, 1.0, t)) ** 1.1 * (1 + 1.2 * (1 - t))
            b = ambil(D2, X * .42 / rad + .1, (Y - cy) * .42 / rad - t * .22, zt * .42 / rad + .6)
            suhu = (1.45 - t * 3.1) + (.55 - d) * .75 + (b - .5) * 1.5 + (a - .5) * .9
            suhu = np.clip(suhu, 0, 1.5) * np.exp(-t * 2.4)
            # bayangan sendiri: ambil kerapatan ke arah cahaya di atas kiri
            s1, _, _ = rapat(X - .07, Y + .14, zt - .05)
            s2, _, _ = rapat(X - .15, Y + .30, zt - .10)
            terang = np.exp(-(s1 + s2) * 1.5)
            abu = (.055 + .16 * t) * (.35 + .65 * a)
            asap = np.stack([abu * 1.04, abu, abu * .95], -1) * (.30 + 1.5 * terang)[..., None]
            e = pijar(suhu) * 2.6
            al = 1 - np.exp(-r * dz * (17 - 6 * t))
            C += (T * al)[..., None] * (asap + e)
            T *= 1 - al
        A = 1 - T
        c = C / np.maximum(A, 1e-3)[..., None]
        c = 1 - np.exp(-c * 1.5)
        im = np.dstack([srgb(c), np.clip(A * 1.06, 0, 1)])
        keluar.append(kotak_tepi(im, 8))
    simpan('ledakan', keluar, 8)


def asap(S=192, F=16, L=40):
    """Gumpalan asap yang berubah bentuk pelan; warna putih, dicat oleh cahaya sekitar di permainan."""
    lin = (np.arange(S) + .5) / S * 2 - 1
    X, Y = np.meshgrid(lin, -lin)
    X, Y = X.astype(np.float32), Y.astype(np.float32)
    LUAS = 1.45
    R0 = np.sqrt(X * X + Y * Y)
    X, Y = X * LUAS, Y * LUAS
    zs = np.linspace(-LUAS, LUAS, L).astype(np.float32)
    keluar = []
    for f in range(F):
        t = f / F
        ph = t * .35
        T = np.ones((S, S), np.float32)
        C = np.zeros((S, S), np.float32)

        def rapat(px, py, pz):
            w = ambil(D3, px * .28 + .2, py * .28 + ph, pz * .28 + .7) - .5
            a = ambil(D1, px * .33 + .5 + w * .2, py * .33 + .1 + ph + w * .2, pz * .33 + .4 - w * .2)
            d = np.sqrt(px * px + py * py + pz * pz)
            return halus(.46, .0, d - .60 + (.5 - a) * 1.25)
        for z in zs:
            zt = np.full_like(X, z)
            r = rapat(X, Y, zt)
            s1, s2 = rapat(X - .06, Y + .16, zt - .06), rapat(X - .14, Y + .36, zt - .14)
            te = .34 + .66 * np.exp(-(s1 + s2) * 1.15)
            al = 1 - np.exp(-r * (2 / L) * 7.5)
            C += T * al * te
            T *= 1 - al
        A = 1 - T
        c = np.clip(C / np.maximum(A, 1e-3), 0, 1)
        im = np.dstack([srgb(c * .95), srgb(c * .955), srgb(c * .965), np.clip(A, 0, 1) * halus(1.0, .74, R0)])
        keluar.append(kotak_tepi(im, 10))
    simpan('asap', keluar, 4)


def moncong(S=256):
    """Delapan bentuk kilatan moncong dari depan, dan empat dari samping."""
    lin = (np.arange(S) + .5) / S * 2 - 1
    X, Y = np.meshgrid(lin, -lin)
    R = np.sqrt(X * X + Y * Y) + 1e-6
    A = np.arctan2(Y, X)
    fr = []
    for i in range(8):
        r = np.random.default_rng(50 + i)
        z = r.uniform(0, 1)
        n = ambil(D1, X * .35 + z, Y * .35 + z * .7, np.full_like(X, z))
        n2 = ambil(D2, np.cos(A) * .4 + z, np.sin(A) * .4 + z, R * .5 + z)
        jml = r.integers(4, 7)
        lid = np.zeros_like(X)
        for j in range(jml):
            a0 = r.uniform(0, 2 * np.pi)
            pj, lb = r.uniform(.45, .95), r.uniform(.10, .26)
            da = np.angle(np.exp(1j * (A - a0)))
            lid = np.maximum(lid, np.exp(-(da / lb) ** 2) * np.clip(1 - R / (pj * (.7 + .6 * n2)), 0, 1) ** .8)
        inti = np.exp(-(R / .20) ** 2) * 1.5 + np.exp(-(R / .42) ** 2) * .55 * (.4 + n)
        T = np.clip(lid * (.55 + .9 * n) + inti, 0, 1.7)
        c = 1 - np.exp(-pijar(T * .95) * 1.25)
        al = np.clip(T * 1.5, 0, 1) * halus(1.0, .82, R)
        fr.append(np.dstack([srgb(c), al]))
    simpan('moncong', fr, 4)
    fr = []
    for i in range(4):
        r = np.random.default_rng(80 + i)
        z = r.uniform(0, 1)
        u, v = (X + 1) / 2, Y
        n = ambil(D1, u * .6 + z, v * .35 + z, np.full_like(X, z))
        n2 = ambil(D2, u * 1.0 + z, v * .7 + z * .4, np.full_like(X, z * .3))
        lb = .05 + .34 * np.sin(np.pi * np.clip(u * 1.05, 0, 1)) ** .8 * (1 - .35 * u)
        T = np.exp(-(v / (lb * (.65 + .8 * n))) ** 2) * np.clip(1.5 - u * 1.65 + (n2 - .5) * 1.1, 0, 1.4) * halus(0, .05, u)
        c = 1 - np.exp(-pijar(T) * 1.25)
        al = np.clip(T * 1.6, 0, 1) * halus(1, .9, u) * halus(1, .85, np.abs(v))
        fr.append(np.dstack([srgb(c), al]))
    simpan('moncong_samping', fr, 2)


def kecil():
    S = 128
    lin = (np.arange(S) + .5) / S * 2 - 1
    X, Y = np.meshgrid(lin, -lin)
    R = np.sqrt(X * X + Y * Y)
    g = np.clip(np.exp(-(R / .16) ** 2) + .35 * np.exp(-(R / .42) ** 2) - .003, 0, 1) * halus(1, .8, R)
    simpan('cahaya', [np.dstack([np.ones((S, S, 3)), g])], 1)
    # percikan memanjang
    t = np.exp(-(X / .07) ** 2) * halus(-1, .75, Y) * halus(1, .8, Y)
    simpan('percik', [np.dstack([np.ones((S, S, 3)), np.clip(t, 0, 1)])], 1)
    # semburan debu saat peluru mengenai tembok
    fr = []
    for i in range(4):
        z = .13 + i * .23
        n = ambil(D1, X * .32 + z, Y * .32 + z, np.full_like(X, z))
        a = halus(.30, 0, R - .52 + (.5 - n) * 1.2)
        c = .55 + .45 * ambil(D2, X * .3 + z, Y * .3 + .1 + z, np.full_like(X, z))
        fr.append(np.dstack([srgb(c), srgb(c * .98), srgb(c * .94), a * .9 * halus(1, .85, R)]))
    simpan('debu', fr, 2)
    # serpihan
    fr = []
    for i in range(4):
        r = np.random.default_rng(i + 5)
        k = r.integers(5, 8)
        an = np.sort(r.uniform(0, 2 * np.pi, k))
        ra = r.uniform(.35, .85, k)
        A = np.arctan2(Y, X) % (2 * np.pi)
        ba = np.interp(A, np.r_[an - 2 * np.pi, an, an + 2 * np.pi], np.r_[ra, ra, ra])
        m = halus(ba + .03, ba - .03, R)
        c = .35 + .4 * (X * -.5 + Y * .7) + .3 * ambil(D2, X * .5, Y * .5, np.full_like(X, .2 * i))
        fr.append(np.dstack([np.clip(np.dstack([c, c, c]), .05, 1), m]))
    simpan('serpihan', fr, 2)
    # derau berulang untuk tampilan layar
    a = D1[:, :, 10]
    a = zoom(np.pad(a, 8, mode='wrap'), 256 / N, order=3)
    m = int(round(8 * 256 / N))
    a = a[m:m + 256, m:m + 256]
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), 'L').save(os.path.join(OUT, 'derau.png'))


if __name__ == '__main__':
    pilih = sys.argv[1:]
    for f in (kecil, moncong, asap, ledakan):
        if not pilih or f.__name__ in pilih:
            t0 = time.time()
            f()
            print(f.__name__, round(time.time() - t0), 'dtk', flush=True)

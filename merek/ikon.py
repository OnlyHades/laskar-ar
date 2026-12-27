# Menyusun ikon dari render prajurit dan lambang.  py -3 ikon.py [pilih]
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
from merek import *

N = 1080


def baca():
    im = Image.open(os.path.join(KE, 'prajurit.png')).convert('RGBA')
    a = np.asarray(im).astype(np.float32) / 255
    c, al = a[..., :3], a[..., 3:]
    # sedikit lebih terang dan tegas supaya terbaca di ukuran kecil
    l = c.mean(-1, keepdims=True)
    c = np.clip(c * 1.28 + 0.010, 0, 1)
    c = c + (c - l * 1.28) * 0.10
    c = np.clip(c, 0, 1)
    c = c * c * (3 - 2 * c) * 0.42 + c * 0.58
    # kaca teropong tetap kuning tua, tidak memutih
    m = np.clip((a[..., :1] - 0.80) / 0.15, 0, 1) * np.clip((a[..., :1] - a[..., 2:3] - 0.22) / 0.2, 0, 1)
    c = c * (1 - m) + c * np.array((1.0, 0.86, 0.52)) * m
    im = Image.fromarray((np.dstack([np.clip(c, 0, 1), al]) * 255).astype(np.uint8), 'RGBA')
    t = im.filter(ImageFilter.UnsharpMask(3, 70, 2))
    t.putalpha(im.getchannel('A'))
    return t


def cahaya(im, kuat=0.75):
    """Pendar di sekitar kaca yang menyala."""
    a = np.asarray(im.convert('RGB')).astype(np.float32) / 255
    al = np.asarray(im.getchannel('A')).astype(np.float32)[..., None] / 255
    m = np.clip((a[..., :1] - 0.80) / 0.15, 0, 1) * np.clip((a[..., :1] - a[..., 2:] - 0.22) / 0.2, 0, 1) * al
    s = Image.fromarray((np.clip(a * m, 0, 1) * 255).astype(np.uint8))
    h = np.zeros_like(a)
    for r, k in ((10, .55), (34, .9), (90, 1.3)):
        h += np.asarray(s.filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255 * k
    return np.clip(h * kuat, 0, 1)


def latar(tepi, tengah, inti, pusat=(0.5, 0.40), n=N):
    y, x = np.mgrid[0:n, 0:n] / n
    d = np.hypot((x - pusat[0]) * 1.0, (y - pusat[1]) * 0.95)
    t = np.clip(d / 0.72, 0, 1)[..., None]
    t = t * t * (3 - 2 * t)
    i = np.exp(-(d / 0.23) ** 2)[..., None]
    c = np.array(tengah) * (1 - t) + np.array(tepi) * t
    c = c * (1 - i * 0.75) + np.array(inti) * i * 0.75
    rng = np.random.default_rng(4)
    c = c + rng.normal(0, 1.1, (n, n, 1))
    return Image.fromarray(np.clip(c, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')


def bentuk(im, g, warna, alfa):
    m = Image.new('L', (im.width * 2, im.height * 2), 0)
    d = ImageDraw.Draw(m)
    for luar, dalam in cincin(affinity.scale(g, 2, 2, origin=(0, 0))):
        d.polygon(luar, fill=int(255 * alfa))
        for x in dalam:
            d.polygon(x, fill=0)
    im.paste(Image.new('RGBA', im.size, warna + (255,)), (0, 0), m.resize(im.size, Image.LANCZOS))
    return im


PANGKAT_BESAR = affinity.translate(PANGKAT, -55.5, -43.5)


def lapis_prajurit(s=0.90, x=34, y=None):
    p = baca()
    n = int(N * s)
    p = p.resize((n, n), Image.LANCZOS)
    k = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    k.paste(p, (x, N - n if y is None else y))
    return k


def gabung(bg, fg, pendar=0.42):
    im = Image.alpha_composite(bg, fg)
    a = np.asarray(im.convert('RGB')).astype(np.float32) / 255
    h = cahaya(fg, pendar)
    a = 1 - (1 - a) * (1 - h)
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def latar_a():
    bg = latar((64, 24, 6), (214, 112, 18), (250, 178, 64))
    # pangkat besar di belakang helm
    return bentuk(bg, affinity.translate(affinity.scale(PANGKAT_BESAR, 26, 26, origin=(0, 0)), 540, 742), (255, 214, 130), 0.26)


def latar_b():
    # lambang besar di belakang prajurit
    bg = latar((8, 10, 10), (34, 38, 36), (72, 62, 44))
    s, o = 6.1, 540 - 305
    bentuk(bg, di(SIKU, o, o + 4, s), TULANG, 1.0)
    return bentuk(bg, di(huruf_lambang, o, o + 4, s), TULANG, 1.0)


def tampak(im):
    """Bagian yang terlihat pada ikon Android: 72 dari 108."""
    a = N * 18 // 108
    return im.crop((a, a, N - a, N - a))


def topeng(im, n, jenis):
    im = im.resize((n * 4, n * 4), Image.LANCZOS)
    m = Image.new('L', im.size, 0)
    d = ImageDraw.Draw(m)
    if jenis == 'bulat':
        d.ellipse((0, 0, n * 4 - 1, n * 4 - 1), fill=255)
    else:
        d.rounded_rectangle((0, 0, n * 4 - 1, n * 4 - 1), n * 4 * 0.23, fill=255)
    im = im.convert('RGBA')
    im.putalpha(m)
    return im.resize((n, n), Image.LANCZOS)


def lambang_datar():
    bg = latar((9, 11, 11), (30, 34, 32), (40, 44, 41), (0.5, 0.45))
    s = 5.1
    o = 540 - 50 * s
    bentuk(bg, di(PUTIH, o, o, s), TULANG, 1)
    return bentuk(bg, di(PANGKAT, o, o, s), KUNING, 1).convert('RGB')


def semua():
    fa = lapis_prajurit()
    return {'A': gabung(latar_a(), lapis_prajurit(0.90, 40)), 'B': gabung(latar_b(), fa, 0.6), 'C': lambang_datar()}


def pasang(pilih):
    """Menulis ikon ke aplikasi dan folder promosi."""
    RES = os.path.join(DI, '..', 'aplikasi', 'app', 'src', 'main', 'res')
    PROMO = os.path.join(DI, 'hasil')
    I = semua()
    bg = {'A': latar_a, 'B': latar_b, 'C': lambang_datar}[pilih]().convert('RGB')
    ke = os.path.join(RES, 'mipmap-xxxhdpi')
    os.makedirs(ke, exist_ok=True)
    bg.resize((432, 432), Image.LANCZOS).save(os.path.join(ke, 'ikon_latar.png'), optimize=True)
    if pilih == 'C':
        fg = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    else:
        fg = lapis_prajurit(0.90, 40 if pilih == 'A' else 34)
        # pendar kaca jadi lapisan tembus pandang di atas prajurit
        h = cahaya(fg, 0.42)
        a = h.max(-1, keepdims=True)
        p = Image.fromarray((np.dstack([h / np.maximum(a, 1e-4), a]) * 255).clip(0, 255).astype(np.uint8), 'RGBA')
        fg = Image.alpha_composite(fg, p)
    fg.resize((432, 432), Image.LANCZOS).save(os.path.join(ke, 'ikon_depan.png'), optimize=True)
    tampak(I[pilih]).resize((512, 512), Image.LANCZOS).save(os.path.join(PROMO, 'ikon_512.png'), optimize=True)
    print('PASANG', pilih, [(f, os.path.getsize(os.path.join(ke, f)) // 1024) for f in os.listdir(ke)])


def sampul():
    """Gambar sampul toko 1024 x 500."""
    W, H, k = 1024, 500, 2
    w, h = W * k, H * k
    y, x = np.mgrid[0:h, 0:w]
    d = np.hypot((x - w * 0.735) / h, (y - h * 0.40) / h)
    t = np.clip(d / 1.12, 0, 1)[..., None]
    t = t * t * (3 - 2 * t)
    i = np.exp(-(d / 0.27) ** 2)[..., None]
    c = np.array((214, 110, 18)) * (1 - t) + np.array((10, 11, 11)) * t
    c = c * (1 - i * .7) + np.array((250, 178, 64)) * i * .7
    c = c + np.random.default_rng(2).normal(0, 1.2, (h, w, 1))
    im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).convert('RGBA')
    bentuk(im, affinity.translate(affinity.scale(PANGKAT_BESAR, 27, 27, origin=(0, 0)), w * .735, h * .69), (255, 214, 130), 0.20)
    p = baca().resize((1100, 1100), Image.LANCZOS)
    f = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    f.paste(p, (int(w * .735) - 580, h - 1000))
    im = Image.fromarray(np.asarray(gabung(im, f)))
    # sisi kiri digelapkan supaya logonya terbaca
    g = np.clip(1 - x / (w * .60), 0, 1)[..., None] ** 0.8 * .72
    im = Image.fromarray((np.asarray(im) * (1 - g) + np.array((8, 9, 9)) * g).astype(np.uint8)).convert('RGBA')
    isi, lebar = kunci_mendatar(0, 0, 1.0)
    s = w * .485 / lebar
    x0, y0 = 88, h * .5 - 50 * s - 26
    bentuk(im, di(box(*isi[-1][0].bounds).buffer(-6), x0, y0, s), ARANG, 1)       # dasar gelap di balik huruf AR
    for g_, w_ in isi:
        bentuk(im, di(g_, x0, y0, s), w_, 1)
    d_ = ImageDraw.Draw(im)
    fo = ImageFont.truetype(r'C:\Windows\Fonts\seguisb.ttf', 35)
    q = x0 + 2
    for ch in 'AUGMENTED REALITY COMBAT':
        d_.text((q, y0 + 100 * s + 34), ch, font=fo, fill=(206, 203, 192))
        q += d_.textlength(ch, font=fo) + 8.6
    im.convert('RGB').resize((W, H), Image.LANCZOS).save(os.path.join(KE, 'sampul_1024x500.png'), optimize=True)


if __name__ == '__main__':
    if len(sys.argv) > 1:
        pasang(sys.argv[1])
        sampul()
        sys.exit()
    I = semua()
    W = Image.new('RGB', (1600, 900), (24, 27, 26))
    # wallpaper HP tiruan supaya terlihat seperti di layar depan
    d = ImageDraw.Draw(W)
    F = r'C:\Windows\Fonts\segoeuib.ttf'
    f1, f2 = ImageFont.truetype(F, 34), ImageFont.truetype(F, 20)
    for i, (k, nama) in enumerate((('A', 'A  Prajurit, latar kuning'), ('B', 'B  Prajurit, latar gelap'), ('C', 'C  Lambang saja'))):
        x = 60 + i * 510
        t = tampak(I[k])
        d.text((x, 36), nama, font=f1, fill=TULANG)
        a = topeng(t, 420, 'kotak')
        W.paste(a, (x, 100), a)
        px = x
        for n, j in ((150, 'bulat'), (110, 'kotak'), (72, 'bulat'), (48, 'bulat')):
            a = topeng(t, n, j)
            W.paste(a, (px, 580 + (150 - n) // 2), a)
            px += n + 18
        a = topeng(t, 110, 'bulat')
        d.rounded_rectangle((x, 760, x + 420, 880), 14, fill=(232, 236, 240))
        W.paste(a.resize((92, 92), Image.LANCZOS), (x + 16, 774), a.resize((92, 92), Image.LANCZOS))
        d.text((x + 126, 806), 'Laskar AR', font=ImageFont.truetype(F, 24), fill=(30, 32, 34))
    W.save(os.path.join(KE, 'pilihan_ikon.png'))

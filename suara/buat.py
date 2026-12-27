# Semua suara permainan dibuat dari nol dengan numpy (tanpa rekaman orang lain).
# py -3 buat.py
import numpy as np, wave, os, sys
from scipy.signal import butter, sosfilt, fftconvolve, sosfiltfilt
SR = 44100
DI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(DI, '..', 'game', 'aset', 'suara')
os.makedirs(OUT, exist_ok=True)
R = np.random.default_rng(270426)


def n(d): return int(round(d * SR))
def t(d): return np.arange(n(d)) / SR
def bising(d): return R.standard_normal(n(d))


def saring(x, lo=None, hi=None, o=2):
    ny = SR / 2
    if lo and hi:
        s = butter(o, [lo / ny, min(hi, ny * .98) / ny], 'band', output='sos')
    elif lo:
        s = butter(o, lo / ny, 'high', output='sos')
    else:
        s = butter(o, min(hi, ny * .98) / ny, 'low', output='sos')
    return sosfilt(s, x)


def env(d, a, h, r, p=1.0):
    """naik a detik, tahan h, turun eksponensial r."""
    x = t(d)
    e = np.where(x < a, x / max(a, 1e-6), np.where(x < a + h, 1.0, np.exp(-(np.maximum(x - a - h, 0)) / r)))
    return e ** p


def tambah(dst, src, di, g=1.0):
    i = n(di)
    if i >= len(dst):
        return dst
    m = min(len(src), len(dst) - i)
    dst[i:i + m] += src[:m] * g
    return dst


def simpan(nama, x, puncak=.92, pudar=.02, ulang=False):
    x = np.asarray(x, float)
    x = x - np.mean(x)
    if not ulang:
        k = min(n(pudar), len(x))
        x[-k:] *= np.linspace(1, 0, k) ** 1.5
    x = x / (np.max(np.abs(x)) + 1e-9) * puncak
    d = (x * 32767 + R.uniform(-.5, .5, len(x))).clip(-32767, 32767).astype('<i2')
    with wave.open(os.path.join(OUT, nama + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(d.tobytes())
    print('%-22s %.2f dtk' % (nama, len(x) / SR))


# ---------- gema luar ruang ----------
def gema(panjang, awal=((.031, .30), (.052, .22), (.087, .20), (.13, .15), (.21, .11), (.34, .07)), gelap=2600, bibit=1):
    """Tanggapan ruang: pantulan awal lalu ekor menyebar; nada tinggi hilang lebih dulu."""
    r = np.random.default_rng(bibit)
    L = n(panjang)
    h = np.zeros(L)
    x = np.arange(L) / SR
    for lo, hi, rt, g in ((60, 250, 1.0, 1.0), (250, 900, .75, .85), (900, 2600, .48, .55), (2600, 7000, .26, .26)):
        nb = saring(r.standard_normal(L), lo, min(hi, gelap * 3), 2)
        h += nb * np.exp(-x * 6.9 / (panjang * rt)) * g
    h *= np.clip(x / .035, 0, 1) ** 1.2
    h /= np.sqrt(np.sum(h ** 2)) + 1e-9
    for d, g in awal:
        i = n(d * r.uniform(.93, 1.07))
        k = saring(r.standard_normal(n(.006)) * np.hanning(n(.006)), None, gelap)
        k /= np.sqrt(np.sum(k ** 2)) + 1e-9
        h[i:i + len(k)] += k * g * 1.6
    return h


def ledak(tau, d=.05):
    """Gelombang tekanan Friedlander."""
    x = t(d)
    return np.exp(-x / tau) * (1 - x / tau)


def tembak(rendah, tubuh, tajam, d=1.6, berat=1.0, ekor=.55, jernih=9000, mekanik=.12, tau=.0011, bibit=1, supersonik=.6, jenuh=3.0):
    """Suara tembakan: retakan, ledakan moncong, dentum, mekanik, gema."""
    global R
    simpan_r = R
    R = np.random.default_rng(1000 + bibit)
    D = .42
    x = t(D)
    s = np.zeros(n(D))
    # retakan supersonik: dua lonjakan N sangat pendek
    s += np.pad(ledak(.00022, .004), (0, len(s) - n(.004))) * supersonik * 1.6
    # ledakan moncong
    for i, (tt, g) in enumerate(((tau, 1.0), (tau * 2.3, .75), (tau * 5.2, .5 * berat))):
        w = ledak(tt, .12)
        s[n(.0006 * i):n(.0006 * i) + len(w)] += w * g
    # semburan gas: derau yang makin gelap
    for lo, hi, r, g in ((2500, jernih, .007, 1.0 * tajam), (900, 3800, .016, .95 * tajam), (300, 1500, .034, .9 * tubuh), (110, 520, .062, .9 * tubuh), (45, 170, .095, .8 * berat)):
        b = saring(bising(D), lo, hi)
        s += b / np.std(b) * .42 * g * env(D, .0004, .0012, r)
    # dentum badan
    f = rendah * (1 + 1.4 * np.exp(-x / .012))
    s += np.sin(2 * np.pi * np.cumsum(f) / SR) * env(D, .001, .004, .055 * berat) * 1.0 * berat
    s = np.tanh(s * jenuh) / np.tanh(jenuh)
    # hentakan logam
    if mekanik:
        m = logam(.12, (1850, 2720, 3910, 5230, 7100), .018, bibit)
        tambah(s, m, .034, mekanik)
        tambah(s, logam(.12, (1430, 2310, 3370, 4800), .022, bibit + 7), .071, mekanik * .8)
    g = gema(d, bibit=bibit % 5 + 1)
    y = np.zeros(n(d + .1))
    tambah(y, s, 0, 1)
    rv = fftconvolve(s, g)[:len(y)]
    tambah(y, rv, 0, ekor * .62 / (np.max(np.abs(rv)) + 1e-9))
    y = saring(y, 32, None)
    y = np.tanh(y * 1.35)
    R = simpan_r
    return y


def logam(d, fs, lama, bibit=0, klik=.6, acak=.02):
    """Benturan logam kecil: nada tak selaras teredam."""
    r = np.random.default_rng(5000 + bibit)
    x = t(d)
    s = np.zeros(n(d))
    for i, f in enumerate(fs):
        f = f * r.uniform(1 - acak, 1 + acak)
        s += np.sin(2 * np.pi * f * x + r.uniform(0, 6.28)) * np.exp(-x / (lama * r.uniform(.6, 1.3) / (1 + i * .22))) / (1 + i * .35)
    c = saring(r.standard_normal(n(d)), 1500, 9500) * np.exp(-x / .0016)
    s = s / (np.max(np.abs(s)) + 1e-9) + c / (np.max(np.abs(c)) + 1e-9) * klik
    return s * np.clip(x / .0003, 0, 1)


def plastik(d, lama=.012, bibit=0, f0=520):
    r = np.random.default_rng(6000 + bibit)
    x = t(d)
    s = np.zeros(n(d))
    for i, k in enumerate((1, 1.72, 2.61, 3.9, 5.3)):
        s += np.sin(2 * np.pi * f0 * k * r.uniform(.96, 1.04) * x) * np.exp(-x / (lama / (1 + i * .5))) / (1 + i * .3)
    c = saring(r.standard_normal(n(d)), 500, 5200) * np.exp(-x / .004)
    return s / np.max(np.abs(s)) * .7 + c / np.max(np.abs(c)) * .7


def gesek(d, lo, hi, kasar=60, bibit=0, bentuk=None):
    r = np.random.default_rng(7000 + bibit)
    x = t(d)
    b = saring(r.standard_normal(n(d)), lo, hi)
    m = saring(np.abs(r.standard_normal(n(d))), None, kasar)
    m = m / np.max(np.abs(m))
    e = np.sin(np.pi * np.clip(x / d, 0, 1)) ** .7 if bentuk is None else bentuk(x / d)
    b = b * (.45 + .55 * m) * e
    return b / (np.max(np.abs(b)) + 1e-9)


def kain(d, bibit=0):
    return gesek(d, 700, 5200, 26, bibit)


def susun(d, *isi):
    y = np.zeros(n(d))
    for s, di, g in isi:
        tambah(y, s, di, g)
    ruang = gema(.22, awal=((.007, .5), (.013, .4), (.021, .3)), gelap=5000, bibit=3)
    rv = fftconvolve(y, ruang)[:len(y)]
    return y + rv * .10


# ---------- 1. tembakan ----------
SENJATA = {
    # nama: rendah tubuh tajam berat ekor jernih mekanik tau supersonik
    'm4a1': (92, .85, 1.0, .85, .60, 10500, .16, .0009, .75),
    'm16a4': (86, .9, 1.05, .92, .64, 10500, .14, .0010, .8),
    'ss2v1': (90, .9, .98, .9, .62, 9800, .17, .0010, .75),
    'ak74m': (84, .95, 1.05, .95, .62, 9800, .20, .0010, .75),
    'ak47': (74, 1.1, .95, 1.12, .66, 8200, .22, .0013, .65),
    'aks74u': (96, 1.1, 1.2, .95, .62, 11000, .20, .0009, .7),
    'mp5': (118, .75, .75, .62, .45, 7600, .20, .0008, .15),
    'ump45': (98, .95, .62, .78, .46, 6200, .20, .0011, .0),
    'awm': (52, 1.25, 1.15, 1.55, .95, 9000, .0, .0020, 1.0),
    'svd': (62, 1.15, 1.1, 1.3, .84, 9000, .16, .0016, .95),
    'm110': (88, .55, .42, .8, .42, 4800, .24, .0012, .55),
    'kar98k': (60, 1.15, 1.1, 1.32, .88, 8600, .0, .0017, .9),
    'm870': (50, 1.4, .95, 1.6, .80, 6800, .0, .0024, .2),
    'glock20': (112, .95, 1.0, .82, .50, 9000, .18, .0010, .35),
    'm1911': (92, 1.05, .82, .95, .52, 7200, .18, .0013, .0),
    'deagle': (68, 1.25, 1.1, 1.25, .70, 8600, .16, .0016, .6),
}


def semua_tembakan():
    for i, (nm, (r, tb, tj, b, e, j, m, ta, sp)) in enumerate(SENJATA.items()):
        d = 1.9 if b > 1.2 else (1.25 if e < .5 else 1.55)
        simpan('tembak_' + nm, tembak(r, tb, tj, d, b, e, j, m, ta, 11 + i, sp, 2.6 if nm != 'm110' else 1.7), .96, .25)
    # tembakan lawan dari jauh: tanpa nada tinggi, gema lebih kuat
    for i, (nm, r, hi, b) in enumerate((('jauh_senapan', 82, 2400, 1.0), ('jauh_jitu', 56, 2000, 1.4), ('jauh_pistol', 100, 2600, .8), ('jauh_shotgun', 52, 1700, 1.5))):
        x = tembak(r, 1.1, .5, 2.0, b, 1.0, 5000, 0, .002, 60 + i, .5)
        y = saring(x, 50, hi, 2)
        tambah(y, y.copy()[:n(1.4)], .18, .28)
        simpan(nm, y, .85, .4)
    simpan('meriam', tembak(58, 1.3, 1.0, .9, 1.4, .6, 7000, .3, .0016, 77, .6), .95, .2)


# ---------- 2. isi ulang dan mekanik ----------
def mekanik():
    baja = (1210, 1980, 2870, 4120, 5900)
    halus = (2400, 3510, 4870, 6600)
    simpan('mag_lepas', susun(.42, (logam(.08, halus, .010, 1), .0, .5), (gesek(.16, 600, 4200, 90, 1), .03, .35), (plastik(.12, .014, 1, 430), .15, .6), (logam(.1, baja, .012, 2, .4), .155, .25), (kain(.2, 1), .1, .12)), .7)
    simpan('mag_pasang', susun(.46, (plastik(.1, .010, 2, 610), .0, .35), (gesek(.13, 700, 4500, 80, 2), .02, .4), (plastik(.14, .016, 3, 360), .16, .9), (logam(.14, baja, .016, 3), .165, .75), (logam(.08, halus, .008, 4), .195, .35)), .85)
    simpan('mag_logam_lepas', susun(.46, (logam(.09, baja, .014, 5), .0, .5), (gesek(.18, 900, 6000, 110, 3), .03, .4), (logam(.16, (820, 1490, 2310, 3700), .022, 6), .17, .65)), .7)
    simpan('mag_logam_pasang', susun(.5, (logam(.09, (900, 1700, 2600, 4100), .012, 7), .0, .45), (gesek(.12, 900, 6000, 100, 4), .03, .4), (logam(.2, (640, 1180, 1960, 3240, 4700), .026, 8), .17, 1.0), (logam(.1, halus, .010, 9), .205, .5)), .9)
    simpan('kokang_mundur', susun(.36, (logam(.08, halus, .009, 10), .0, .35), (gesek(.13, 1000, 7000, 130, 5), .015, .55), (logam(.18, baja, .020, 11), .14, .95)), .85)
    simpan('kokang_maju', susun(.40, (gesek(.07, 1200, 7500, 140, 6), .0, .4), (logam(.22, (880, 1520, 2440, 3680, 5400), .026, 12), .066, 1.0), (logam(.1, halus, .010, 13), .086, .4)), .95)
    simpan('slide_mundur', susun(.28, (gesek(.085, 1500, 8500, 160, 7), .0, .5), (logam(.14, (1500, 2550, 3800, 5600), .014, 14), .085, .8)), .8)
    simpan('slide_maju', susun(.32, (logam(.06, halus, .006, 15), .0, .3), (gesek(.05, 1500, 8500, 160, 8), .005, .4), (logam(.18, (1180, 2150, 3300, 5100), .018, 16), .052, 1.0)), .92)
    simpan('pompa_mundur', susun(.34, (gesek(.12, 500, 5200, 110, 9), .0, .6), (plastik(.1, .012, 5, 300), .005, .35), (logam(.2, (700, 1290, 2180, 3400), .024, 17), .12, 1.0)), .92)
    simpan('pompa_maju', susun(.38, (gesek(.12, 500, 5200, 110, 10), .0, .55), (logam(.22, (760, 1420, 2360, 3820, 5200), .026, 18), .118, 1.0), (plastik(.12, .014, 6, 260), .121, .5)), .95)
    simpan('baut_buka', susun(.5, (logam(.1, baja, .012, 19), .0, .7), (gesek(.06, 1200, 7000, 130, 11), .02, .3), (gesek(.15, 900, 6500, 140, 12), .13, .6), (logam(.18, (930, 1610, 2590, 4020), .022, 20), .27, .95)), .85)
    simpan('baut_tutup', susun(.52, (gesek(.15, 900, 6500, 140, 13), .0, .6), (logam(.18, (1010, 1770, 2830, 4300), .020, 21), .15, .85), (logam(.16, (780, 1500, 2320, 3900), .020, 22), .27, 1.0)), .9)
    simpan('isi_peluru', susun(.30, (plastik(.1, .010, 7, 480), .0, .4), (gesek(.09, 700, 5000, 120, 14), .02, .55), (logam(.14, (1350, 2260, 3450, 4900), .013, 23), .105, .85)), .75)
    simpan('isi_klip', susun(.62, *[(logam(.09, (1700, 2900, 4300), .008, 24 + i), .02 + i * .062, .55) for i in range(5)], (gesek(.34, 1100, 7500, 60, 15), .0, .5), (logam(.2, (1900, 3050, 4700, 6900), .035, 31), .43, .55)), .8)
    simpan('klik_kosong', susun(.16, (logam(.09, (2100, 3300, 5100), .006, 32, 1.0), .0, 1.0), (plastik(.06, .005, 8, 900), .002, .3)), .55)
    simpan('selektor', susun(.12, (logam(.07, (2900, 4300, 6100), .005, 33, 1.0), .0, 1.0)), .45)
    simpan('bidik_naik', susun(.26, (kain(.2, 2), .0, .8), (plastik(.05, .006, 9, 700), .10, .25)), .30)
    simpan('bidik_turun', susun(.24, (kain(.18, 3), .0, .8)), .24)
    simpan('ganti_senjata', susun(.6, (kain(.3, 4), .0, .7), (plastik(.1, .012, 10, 380), .16, .55), (logam(.12, baja, .012, 34), .30, .5), (kain(.2, 5), .32, .5)), .55)
    for i in range(3):
        y = np.zeros(n(.95))
        tt, g = .0, 1.0
        for j in range(5 + i):
            tambah(y, logam(.16, (3650 + 240 * i, 5480 + 310 * i, 7350, 9900), .030, 40 + i * 9 + j, .5, .04), tt, g)
            tt += (.16 - .02 * j) * np.random.default_rng(i * 9 + j).uniform(.75, 1.15) * g ** .3
            g *= .58
        simpan('selongsong_%d' % (i + 1), y, .5, .1)
    y = np.zeros(n(.7))
    for j, (d, g) in enumerate(((0, 1), (.13, .55), (.22, .3), (.28, .16))):
        tambah(y, plastik(.12, .012, 20 + j, 640 + j * 60), d, g)
        tambah(y, logam(.09, (2300, 3700, 5300), .010, 70 + j), d, g * .35)
    simpan('selongsong_shotgun', y, .5, .1)


# ---------- 3. granat ----------
def granat():
    simpan('pin', susun(.42, (gesek(.07, 2500, 9500, 160, 20), .0, .5), (logam(.32, (3120, 4710, 6890, 8800), .075, 80, .7), .062, .9), (logam(.12, (2400, 3900), .014, 81), .115, .3)), .65)
    x = t(.5)
    simpan('tuas_lepas', logam(.5, (2650, 3990, 5420, 7600), .11, 82, .9) * (1 + .25 * np.sin(2 * np.pi * 27 * x)), .6)
    simpan('lempar', susun(.45, (gesek(.32, 250, 1600, 20, 21, lambda u: np.sin(np.pi * np.clip(u, 0, 1)) ** 2.2), .0, 1.0), (kain(.24, 6), .0, .5)), .55)
    for i in range(2):
        y = np.zeros(n(.5))
        tambah(y, logam(.3, (980 + 90 * i, 1840, 2930, 4100), .030, 84 + i), 0, 1)
        x = t(.3)
        tambah(y, np.sin(2 * np.pi * 130 * x) * np.exp(-x / .02), 0, .8)
        tambah(y, logam(.2, (1100, 2010, 3300), .018, 87 + i), .16, .4)
        simpan('pantul_%d' % (i + 1), y, .7, .05)

    def ledakan(d, dalam, jernih, puing, bibit):
        global R
        R = np.random.default_rng(bibit)
        x = t(d)
        s = np.zeros(n(d))
        for tt, g in ((.0008, 1.2), (.004, 1.0), (.012, .9), (.030, .8)):
            tambah(s, ledak(tt, .35), 0, g)
        for lo, hi, r, g in ((2500, jernih, .030, .9), (700, 3000, .085, 1.0), (180, 900, .24, 1.1), (50, 260, .46, 1.25), (24, 90, .75, 1.35)):
            b = saring(bising(d), lo, hi)
            s += b / np.std(b) * .40 * g * env(d, .001, .012, r)
        f = dalam * (1 + 2.2 * np.exp(-x / .05))
        s += np.sin(2 * np.pi * np.cumsum(f) / SR) * env(d, .002, .03, .33) * 1.5
        s = np.tanh(s * 2.6)
        rv = fftconvolve(s, gema(2.2, bibit=4))[:len(s)]
        s += rv / np.max(np.abs(rv)) * .55
        if puing:      # serpihan jatuh
            for j in range(46):
                w = R.uniform(.28, d - .4)
                g = R.uniform(.03, .13) * np.exp(-(w - .3) * 1.0)
                tambah(s, plastik(.07, .006, 200 + j, R.uniform(600, 2200)), w, g)
        return np.tanh(s * 1.2)
    simpan('ledakan', ledakan(3.2, 38, 9000, True, 91), .98, .8)
    simpan('ledakan_drone', ledakan(2.2, 52, 9500, True, 92), .95, .6)
    simpan('ledakan_jauh', saring(ledakan(3.0, 34, 3000, False, 93), 28, 620), .9, .9)
    # granat kilat: retakan sangat keras dan pendek
    R2 = np.random.default_rng(94)
    y = tembak(66, 1.2, 1.7, 2.3, 1.5, .9, 14000, 0, .0011, 95, 1.6, 5.0)
    simpan('kilat', y, .99, .5)
    # telinga berdenging
    x = t(6.0)
    d = np.zeros(len(x))
    for f, g in ((3820, 1.0), (3827, .7), (6120, .28), (7480, .14)):
        d += np.sin(2 * np.pi * f * x + .6 * np.sin(2 * np.pi * .7 * x)) * g
    d *= np.minimum(x / .05, 1) * np.exp(-np.maximum(x - 1.6, 0) / 1.35)
    d += saring(R2.standard_normal(len(x)), 30, 160) * .5 * np.exp(-x / 1.0)
    simpan('denging', d, .55, .6)
    # asap: letupan sumbu lalu desis
    x = t(4.0)
    des = saring(bising(4.0), 1800, 9500) * (.55 + .45 * saring(np.abs(bising(4.0)), None, 9) / .8)
    des += saring(bising(4.0), 300, 1500) * .5
    e = np.minimum(x / .12, 1) * np.where(x < 2.6, 1, np.exp(-(x - 2.6) / .55))
    y = des / np.max(np.abs(des)) * e
    tambah(y, tembak(130, .8, .5, .5, .6, .2, 5000, 0, .001, 97, 0)[:n(.4)], 0, .7)
    simpan('asap', y, .62, .3)


# ---------- 4. pemain ----------
def pemain():
    x = t(.14)
    simpan('kena', susun(.16, (np.sin(2 * np.pi * 1850 * x) * np.exp(-x / .012) + .6 * np.sin(2 * np.pi * 2770 * x) * np.exp(-x / .008), 0, 1), (plastik(.06, .006, 30, 800), 0, .5)), .5)
    simpan('kena_kepala', susun(.4, (logam(.36, (2350, 3530, 4710, 7060), .070, 100, .9), 0, 1)), .55)
    x = t(.5)
    s = np.sin(2 * np.pi * 620 * x) * np.exp(-x / .10) + np.sin(2 * np.pi * 930 * x) * np.exp(-np.maximum(x - .07, 0) / .13) * (x > .07)
    simpan('kena_mati', s + susun(.5, (plastik(.1, .02, 31, 200), 0, .9)), .55, .1)
    # tubuh tertembak
    for i in range(3):
        x = t(.45)
        s = np.sin(2 * np.pi * (78 + 7 * i) * x * (1 + .6 * np.exp(-x / .02))) * np.exp(-x / .06)
        b = saring(bising(.45), 180, 1400) * np.exp(-x / .022)
        s = np.tanh((s + b / np.max(np.abs(b)) * .8) * 2)
        simpan('luka_%d' % (i + 1), s, .85, .1)
    # peluru lewat
    for i in range(3):
        x = t(.42)
        c = .10 + .02 * i
        f = 2600 - 1700 / (1 + np.exp(-(x - c) * 60))
        ph = 2 * np.pi * np.cumsum(f) / SR
        a = 1 / (1 + ((x - c) / .030) ** 2)
        b = saring(bising(.42), 900, 7500)
        s = (np.sin(ph) * .22 + b / np.max(np.abs(b))) * a
        k = np.zeros(len(x))
        tambah(k, ledak(.00025, .004), c - .012, 1.8)
        simpan('peluru_lewat_%d' % (i + 1), s + k, .75, .08)
    for i in range(2):
        x = t(.8)
        f = (3900 - 900 * i) * np.exp(-x * 1.5) * (1 + .012 * np.sin(2 * np.pi * 31 * x))
        s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-x / .16) * np.minimum(x / .004, 1)
        s += logam(.8, (1900, 3300, 4700, 7000), .02, 110 + i) * .9
        simpan('pantul_peluru_%d' % (i + 1), s, .55, .1)
    # tembok/tanah tertembak
    for i in range(3):
        x = t(.35)
        b = saring(bising(.35), 350 + 120 * i, 5200) * np.exp(-x / .018)
        s = b / np.max(np.abs(b)) + np.sin(2 * np.pi * 150 * x) * np.exp(-x / .015) * .7
        for j in range(9):
            tambah(s, plastik(.04, .004, 300 + i * 20 + j, R.uniform(900, 2600)), R.uniform(.04, .28), R.uniform(.05, .2))
        simpan('dinding_%d' % (i + 1), s, .7, .1)
    # detak jantung (ulang, 0.86 detik)
    x = t(.86)
    s = np.zeros(len(x))
    for d, g in ((0.02, 1), (.24, .72)):
        z = t(.2)
        tambah(s, np.sin(2 * np.pi * 52 * z * (1 + .5 * np.exp(-z / .015))) * np.exp(-z / .045) * np.minimum(z / .004, 1), d, g)
    simpan('jantung', s, .8, ulang=True)
    x = t(1.3)
    b = saring(bising(1.3), 500, 3300)
    e = np.exp(-((x - .28) / .16) ** 2) + .8 * np.exp(-((x - .88) / .22) ** 2)
    simpan('napas', b * e, .35, .1)
    simpan('obat', susun(1.5, (gesek(.24, 1200, 8000, 45, 40), .0, .7), (plastik(.1, .008, 40, 700), .30, .5), (kain(.5, 41), .42, .8), (gesek(.18, 2500, 9500, 120, 42), .98, .8), (plastik(.1, .010, 41, 420), 1.2, .5)), .6)


# ---------- 5. drone ----------
def drone():
    def dengung(d, f0, daun, kasar, hi, nada, bibit):
        """Dengung baling; dibuat berulang mulus karena semua nada kelipatan 1/d."""
        r = np.random.default_rng(bibit)
        N = n(d)
        x = np.arange(N) / SR
        s = np.zeros(N)
        for m in range(4):
            f = round(f0 * (1 + r.uniform(-.018, .018)) * d) / d
            wob = .35 * np.sin(2 * np.pi * round(r.uniform(2, 6)) * x / d * 1.0 + r.uniform(0, 6))
            for h in range(1, 22):
                fr = f * h * (1 if h % daun else 1)
                if fr > hi:
                    break
                g = nada / h ** .85 * (1.6 if h % daun == 0 else .7)
                s += np.sin(2 * np.pi * fr * x + h * wob + r.uniform(0, 6.28)) * g
        # derau udara berulang lewat FFT
        F = np.zeros(N // 2 + 1, complex)
        fq = np.fft.rfftfreq(N, 1 / SR)
        amp = np.exp(-((np.log(np.maximum(fq, 1)) - np.log(hi * .42)) / .75) ** 2)
        F = amp * np.exp(1j * r.uniform(0, 6.28, len(fq)))
        b = np.fft.irfft(F, N)
        b /= np.std(b)
        s /= np.std(s)
        y = s + b * kasar * (1 + .3 * np.sin(2 * np.pi * round(f0 * daun * d / 4) / d * x))
        return y
    simpan('drone_pengintai', dengung(1.5, 172, 2, .55, 7200, 1, 1), .6, ulang=True)
    simpan('drone_penyerang', dengung(1.5, 96, 2, .60, 5200, 1, 2), .75, ulang=True)
    simpan('drone_bos', dengung(1.5, 61, 5, .75, 4200, 1, 3), .85, ulang=True)
    x = t(.5)
    simpan('kunci_target', np.sin(2 * np.pi * 1480 * x) * (np.sin(2 * np.pi * 9 * x) > 0) * .8, .35, .02)
    x = t(1.6)
    b = saring(bising(1.6), 300, 6500)
    e = np.minimum(x / .02, 1) * (np.exp(-x / .5))
    s = b / np.max(np.abs(b)) * e + saring(bising(1.6), 60, 260) * .3 * e
    simpan('roket', np.tanh(s * 2.4), .9, .3)
    y = np.zeros(n(1.2))
    x = t(1.2)
    f = 420 * np.exp(-x * 1.7) + 60
    y += np.tanh(np.sin(2 * np.pi * np.cumsum(f) / SR) * 2) * np.exp(-x / .5) * .5
    tambah(y, gesek(.6, 1500, 8000, 40, 60), .05, .5)
    simpan('drone_jatuh', y, .7, .2)


# ---------- 6. tampilan dan musik ----------
def antarmuka():
    simpan('tombol', susun(.10, (plastik(.06, .005, 50, 1150), 0, .8), (logam(.05, (3100, 4900), .003, 120), .004, .35)), .4)
    simpan('kembali', susun(.12, (plastik(.07, .007, 51, 720), 0, .9)), .4)
    simpan('pasang', susun(.4, (plastik(.1, .010, 52, 420), .0, .5), (logam(.18, (1300, 2300, 3500), .018, 121), .07, .9)), .55)
    x = t(.16)
    simpan('hitung', np.sin(2 * np.pi * 880 * x) * np.exp(-np.maximum(x - .06, 0) / .02), .4, .02)
    # peluit wasit tanda mulai
    x = t(.95)
    f = 2850 + 95 * np.sin(2 * np.pi * 38 * x)
    a = np.minimum(x / .02, 1) * np.where(x > .82, np.exp(-(x - .82) / .03), 1) * (.75 + .25 * np.sin(2 * np.pi * 38 * x))
    simpan('peluit', np.sin(2 * np.pi * np.cumsum(f) / SR) * a + saring(bising(.95), 2200, 5200) * .12 * a, .6, .05)

    def nada(f, d, a=.02, r=.5, jenis='kuningan'):
        x = t(d)
        s = np.zeros(len(x))
        bk = np.minimum(x / .08, 1)
        for h in range(1, 13):
            if f * h > 9000:
                break
            s += np.sin(2 * np.pi * f * h * x + .25 * np.sin(2 * np.pi * 5 * x)) / h ** (1.9 - .8 * bk.mean())
        return s * np.minimum(x / a, 1) * np.where(x > d - r, np.clip((d - x) / r, 0, 1) ** 1.4, 1)

    def tambur(d=.5, f=70, k=1.0, bibit=0):
        r = np.random.default_rng(bibit)
        x = t(d)
        s = np.sin(2 * np.pi * f * x * (1 + .5 * np.exp(-x / .03))) * np.exp(-x / .16)
        b = saring(r.standard_normal(len(x)), 140, 2400) * np.exp(-x / .03)
        return np.tanh((s + b / np.max(np.abs(b)) * .5) * 1.6) * k

    def senar(d=.16, bibit=0):
        r = np.random.default_rng(bibit)
        x = t(d)
        b = saring(r.standard_normal(len(x)), 1400, 8000) * np.exp(-x / .040)
        return b / np.max(np.abs(b)) + np.sin(2 * np.pi * 190 * x) * np.exp(-x / .03) * .5
    ru = gema(1.6, bibit=2, gelap=3000)

    def ruang(y, g=.4):
        rv = fftconvolve(y, ru)[:len(y)]
        return y + rv / (np.max(np.abs(rv)) + 1e-9) * np.max(np.abs(y)) * g
    y = np.zeros(n(3.6))
    for d, f in ((0, 196), (.28, 261.6), (.56, 329.6), (.84, 392)):
        tambah(y, nada(f, .5 if f < 390 else 2.0, .02, .3 if f < 390 else 1.2), d, .5)
        tambah(y, tambur(.5, 72, 1, int(f)), d, 1.0)
    for f in (130.8, 196, 261.6, 329.6):
        tambah(y, nada(f, 2.2, .04, 1.4), .84, .25)
    simpan('menang', ruang(y), .8, .6)
    y = np.zeros(n(3.4))
    for d, f in ((0, 220), (.5, 207.6), (1.0, 174.6)):
        tambah(y, nada(f, .7 if f > 200 else 2.1, .06, .4 if f > 200 else 1.5), d, .5)
        tambah(y, nada(f / 2, .7 if f > 200 else 2.1, .06, .4 if f > 200 else 1.5), d, .5)
    tambah(y, tambur(.8, 48, 1.4, 5), 1.0, 1)
    simpan('kalah', ruang(y), .75, .7)
    # musik menu: derap tambur perang pelan dan dengung rendah, 16 ketuk pada 84 bpm, berulang mulus
    bt = 60 / 84
    L = n(bt * 32)
    y = np.zeros(L + n(3))
    pola = [(0, 1.0), (1.5, .6), (2, .85), (3.5, .5), (4, 1.0), (5.5, .55), (6, .9), (6.75, .5), (7.25, .6)]
    for bar in range(4):
        for b, g in pola:
            tambah(y, tambur(.7, 56 if b in (0, 4) else 66, g, int(bar * 100 + b * 10)), (bar * 8 + b) * bt, 1)
        for q in range(16):
            if bar == 3 and q >= 12 or q in (4, 12):
                for z in range(3 if bar == 3 and q >= 12 else 1):
                    tambah(y, senar(.16, bar * 50 + q * 3 + z), (bar * 8 + q / 2 + z / 6) * bt, .20 + .05 * z)
    akor = [(55, 82.4, 110, 164.8), (55, 82.4, 110, 174.6), (43.65, 87.3, 130.8, 174.6), (49, 73.4, 98, 146.8)]
    for bar, ak in enumerate(akor):
        for f in ak:
            z = nada(f, bt * 8 + 1.4, 1.2, 1.4)
            z = saring(z, None, 900)
            tambah(y, z, bar * 8 * bt, .16)
    for (b, f, d) in ((8, 220, 3.5), (12, 233.1, 3.5), (16, 261.6, 5), (22, 246.9, 1.8), (24, 196, 5.5)):
        tambah(y, saring(nada(f, d * bt, .25, .8), None, 1800), b * bt, .13)
    y = ruang(y, .35)
    y[:n(3)] += y[L:L + n(3)]        # ekor dilipat ke awal supaya sambungannya mulus
    simpan('musik_menu', np.tanh(y[:L] * .9), .7, ulang=True)
    # angin lapangan untuk latar pertandingan
    N = n(6.0)
    r = np.random.default_rng(9)
    fq = np.fft.rfftfreq(N, 1 / SR)
    amp = 1 / np.maximum(fq, 40) ** .9 * (fq < 1500) * (fq > 40)
    b = np.fft.irfft(amp * np.exp(1j * r.uniform(0, 6.28, len(fq))), N)
    x = np.arange(N) / SR
    simpan('angin', b / np.std(b) * (1 + .4 * np.sin(2 * np.pi * x / 6) + .2 * np.sin(2 * np.pi * 3 * x / 6)), .35, ulang=True)


if __name__ == '__main__':
    pilih = sys.argv[1:]
    for f in (semua_tembakan, mekanik, granat, pemain, drone, antarmuka):
        if not pilih or f.__name__ in pilih:
            f()
    tot = sum(os.path.getsize(os.path.join(OUT, a)) for a in os.listdir(OUT) if a.endswith('.wav'))
    print('JUMLAH', len(os.listdir(OUT)), 'berkas', round(tot / 1e6, 1), 'MB')

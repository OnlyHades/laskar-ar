# Mengganti potongan teks di berkas. Dipakai: from ganti import ganti
import io


def ganti(berkas, *pasangan):
    t = io.open(berkas, encoding='utf-8', newline='').read().replace('\r\n', '\n')
    for a, b in pasangan:
        n = t.count(a)
        if n != 1:
            print('PERIKSA %s: %d kali: %r' % (berkas.split('\\')[-1], n, a[:70]))
            if n == 0:
                continue
        t = t.replace(a, b)
    io.open(berkas, 'w', encoding='utf-8', newline='').write(t)

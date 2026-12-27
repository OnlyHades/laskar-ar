# Setelan impor gambar: senjata dimampatkan untuk HP, efek dan ikon diberi mipmap.
import os, re, glob
D = r'E:\LaskarSinar\game\aset'
KECIL = {'glock20', 'm1911', 'deagle', 'granat', 'kilat', 'asap', 'pengintai', 'penyerang', 'bos', 'selongsong'}
n = 0


def ubah(f, d):
    global n
    s = open(f, encoding='utf-8').read()
    a = s
    for k, v in d.items():
        s = re.sub(r'(?m)^%s=.*$' % re.escape(k), '%s=%s' % (k, v), s)
    if s != a:
        open(f, 'w', encoding='utf-8', newline='\n').write(s)
        n += 1


for f in glob.glob(D + r'\senjata\*.png.import') + glob.glob(D + r'\tangan\*.png.import'):
    nm = os.path.basename(f)[:-len('.png.import')]
    dasar, _, jenis = nm.rpartition('_')
    ubah(f, {'compress/mode': 2, 'mipmaps/generate': 'true', 'detect_3d/compress_to': 0,
             'compress/normal_map': 1 if jenis == 'normal' else 2,
             'process/size_limit': 1024 if (dasar in KECIL or jenis != 'warna') else 0})
for f in glob.glob(D + r'\efek\*.png.import') + glob.glob(D + r'\gambar\*.png.import'):
    ubah(f, {'mipmaps/generate': 'true', 'detect_3d/compress_to': 0})
print('diubah', n)

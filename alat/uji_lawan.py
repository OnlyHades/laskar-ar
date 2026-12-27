# Menjalankan satu pertandingan dengan beberapa pemain di komputer ini.
# py -3 uji_lawan.py <mode> <jumlah> [foto] [batas detik]
import subprocess, sys, os, time, re
G = r'E:\LaskarSinar\alat\godot\Godot_v4.8-stable_win64_console.exe'
mode, n = sys.argv[1], int(sys.argv[2])
foto = 'foto' in sys.argv
batas = int(sys.argv[-1]) if sys.argv[-1].isdigit() and len(sys.argv) > 3 else 280
D = r'E:\LaskarSinar\uji\lawan'
os.makedirs(D, exist_ok=True)
P = []
for i in range(n):
    a = [G, '--path', r'E:\LaskarSinar\game', '--audio-driver', 'Dummy']
    a += ['--windowed', '--resolution', '1600x720'] if i == 0 and foto else ['--headless']
    a += ['--', 'uji=lawan', 'ke=%d' % i, 'n=%d' % n, 'mode=' + mode, 'port=25567', 'simpan=uji%d' % i, 'cepat=1.6'] + [x for x in sys.argv if x.startswith('kabur=')]
    if i == 0 and foto:
        a.append('foto=1')
    P.append((subprocess.Popen(a, stdout=open(D + r'\o%d.txt' % i, 'wb'), stderr=open(D + r'\e%d.txt' % i, 'wb')), i))
t = time.time()
for p, i in P:
    try:
        p.wait(max(1, batas - (time.time() - t)))
    except subprocess.TimeoutExpired:
        print('LEWAT WAKTU', i)
        subprocess.run(['taskkill', '/PID', str(p.pid), '/T', '/F'], capture_output=True)
print('lama %.0f detik' % (time.time() - t))
gagal = {}
for p, i in P:
    for l in open(D + r'\o%d.txt' % i, encoding='utf-8', errors='replace'):
        if re.match('UJI|HASIL|LEMBAR', l):
            print(i, l.strip())
    for l in open(D + r'\e%d.txt' % i, encoding='utf-8', errors='replace'):
        if 'ERROR' in l or 'at:' in l and 'res://' in l:
            gagal.setdefault(l.strip(), []).append(i)
for k in list(gagal)[:25]:
    print('GALAT', k, 'di', sorted(set(gagal[k])), len(gagal[k]))

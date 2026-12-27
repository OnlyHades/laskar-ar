# Ringkasan laporan jatuh aplikasi di iPhone tiruan: sebabnya dan tempat jatuhnya.
import glob, json, os, time

for _ in range(10):
    berkas = sorted(glob.glob(os.path.expanduser('~/Library/Logs/DiagnosticReports/LaskarAR*.ips')), key=os.path.getmtime)
    if berkas:
        break
    time.sleep(2)
if not berkas:
    print('tidak ada laporan jatuh')
    raise SystemExit
kepala, isi = open(berkas[-1], encoding='utf-8', errors='replace').read().split('\n', 1)
d = json.loads(isi)
print(os.path.basename(berkas[-1]), d.get('exception'), d.get('termination'))
print('asi', d.get('asi'))
gambar = d.get('usedImages', [])
for t in d.get('threads', []):
    if t.get('triggered'):
        print('utas', t.get('name') or t.get('queue'))
        for f in t.get('frames', [])[:28]:
            n = gambar[f['imageIndex']].get('name') if f.get('imageIndex', -1) < len(gambar) else '?'
            print('  ', n, f.get('symbol', hex(f.get('imageOffset', 0))), f.get('symbolLocation', ''))

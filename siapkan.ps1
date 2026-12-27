# Mengekspor permainan Godot ke folder yang ikut masuk ke aplikasi Android.
$akar = $PSScriptRoot
$g = Join-Path $akar 'alat\godot\Godot_v4.8-stable_win64_console.exe'
$zip = Join-Path $akar 'uji\isi.zip'
$isi = Join-Path $akar 'aplikasi\isi-permainan'
if (Test-Path $zip) { Remove-Item $zip -Force }
$p = Start-Process $g -ArgumentList '--headless', '--path', (Join-Path $akar 'game'), '--export-pack', 'Android', $zip -PassThru -NoNewWindow -Wait -RedirectStandardOutput (Join-Path $akar 'uji\ekspor_o.txt') -RedirectStandardError (Join-Path $akar 'uji\ekspor_e.txt')
Get-Content (Join-Path $akar 'uji\ekspor_e.txt') | Where-Object { $_ -match 'ERROR|WARNING' } | Select-Object -First 20
if (-not (Test-Path $zip)) { Write-Output 'Ekspor gagal'; exit 1 }
if (Test-Path $isi) { Remove-Item $isi -Recurse -Force }
New-Item -ItemType Directory -Force $isi | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::ExtractToDirectory($zip, $isi)
$u = Get-ChildItem $isi -Recurse -File -Force | Measure-Object Length -Sum
Write-Output ("Isi permainan: {0} berkas, {1:N1} MB" -f $u.Count, ($u.Sum / 1MB))

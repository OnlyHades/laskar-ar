param([string]$uji, [string]$lain = '', [int]$batas = 170, [string]$ukuran = '1600x720')
$g = 'E:\LaskarSinar\alat\godot\Godot_v4.8-stable_win64_console.exe'
$a = @('--path', 'E:\LaskarSinar\game', '--windowed', '--resolution', $ukuran, '--audio-driver', 'Dummy', '--', "uji=$uji", 'simpan=uji')
if ($lain) { $a += $lain.Split(' ') }
$p = Start-Process $g -ArgumentList $a -NoNewWindow -PassThru -RedirectStandardError E:\LaskarSinar\uji\g_err.txt -RedirectStandardOutput E:\LaskarSinar\uji\g_out.txt
$null = $p.Handle
if (-not $p.WaitForExit($batas * 1000)) { 'LEWAT WAKTU'; Get-CimInstance Win32_Process -Filter "ParentProcessId=$($p.Id)" | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }; if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force } }
Get-Content E:\LaskarSinar\uji\g_out.txt | Where-Object { $_ -match 'POTRET|LEMBAR|USAI|HASIL|LAJU|Vulkan|UJI' }
Get-Content E:\LaskarSinar\uji\g_err.txt | Select-Object -First 45
exit 0

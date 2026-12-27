# Menjalankan uji dengan mode grafis cadangan (OpenGL), seperti HP yang tidak mendukung Vulkan.
param([string]$Uji, [string]$Lain = '', [int]$Batas = 120)
$g = 'E:\LaskarSinar\alat\godot\Godot_v4.8-stable_win64_console.exe'
$a = @('--path','E:\LaskarSinar\game','--windowed','--resolution','1600x720','--audio-driver','Dummy','--rendering-method','gl_compatibility','--',"uji=$Uji",'simpan=ujigl')
if ($Lain) { $a += $Lain.Split(' ') }
$p = Start-Process $g -ArgumentList $a -PassThru -NoNewWindow -RedirectStandardOutput E:\LaskarSinar\uji\gl_o.txt -RedirectStandardError E:\LaskarSinar\uji\gl_e.txt
if (-not $p.WaitForExit($Batas * 1000)) { taskkill /PID $p.Id /T /F | Out-Null; "LEWAT WAKTU $Uji" }
Get-Content E:\LaskarSinar\uji\gl_o.txt | Select-String 'HASIL|LAJU|LEMBAR|POTRET|USAI|UJI'
Get-Content E:\LaskarSinar\uji\gl_e.txt | Select-Object -First 14

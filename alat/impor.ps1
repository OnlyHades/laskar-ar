$g = 'E:\LaskarSinar\alat\godot\Godot_v4.8-stable_win64_console.exe'
& $g --headless --path E:\LaskarSinar\game --import 2>$null | Out-Null
$a = py -3 E:\LaskarSinar\alat\atur_impor.py
$a
if ($a -ne 'diubah 0') { & $g --headless --path E:\LaskarSinar\game --import 2>$null | Out-Null }
exit 0

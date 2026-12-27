# Memeriksa APK: izin, layanan, tanda tangan, dan isi.
param([string]$Apk = 'E:\LaskarSinar\aplikasi\app\build\outputs\apk\release\app-release.apk')
$bt = (Get-ChildItem E:\LaskarSinar\alat\sdk\build-tools -Directory | Select-Object -Last 1).FullName
$env:JAVA_HOME = (Get-ChildItem E:\LaskarSinar\alat\jdk -Directory | Select-Object -First 1).FullName
"{0:N1} MB" -f ((Get-Item $Apk).Length / 1MB)
& "$bt\aapt2.exe" dump badging $Apk | Select-String "package:|sdkVersion|uses-permission|native-code"
$m = & "$bt\aapt2.exe" dump xmltree $Apk --file AndroidManifest.xml
"pengirim statistik: " + @($m | Select-String 'TransportBackendDiscovery').Count + "; WorkManagerInitializer: " + @($m | Select-String 'WorkManagerInitializer').Count
& "$bt\apksigner.bat" verify --print-certs $Apk | Select-Object -First 3
& "$bt\zipalign.exe" -c -P 16 4 $Apk; "zipalign $LASTEXITCODE"

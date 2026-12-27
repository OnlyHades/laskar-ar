# Membangun Laskar AR dengan alat di folder "alat". Tidak ada yang dipasang ke Windows.
# Contoh:  .\bangun.ps1 assembleDebug
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Tugas = @('assembleDebug'))
$akar = $PSScriptRoot
$alat = Join-Path $akar 'alat'
$env:JAVA_HOME = (Get-ChildItem (Join-Path $alat 'jdk') -Directory | Select-Object -First 1).FullName
$env:ANDROID_HOME = Join-Path $alat 'sdk'
$env:ANDROID_USER_HOME = Join-Path $alat 'android-home'
$env:GRADLE_USER_HOME = Join-Path $alat 'gradle-home'
$gradle = (Get-ChildItem (Join-Path $alat 'gradle') -Directory | Select-Object -First 1).FullName
& (Join-Path $gradle 'bin\gradle.bat') -p (Join-Path $akar 'aplikasi') --console=plain --no-daemon @Tugas
exit $LASTEXITCODE
#!/bin/bash
# Di Mac: membangun aplikasi untuk iPhone asli tanpa tanda tangan.
# ipa.sh <folder proyek> <berkas ipa>
set -euo pipefail
proyek=$1
mkdir -p "$(dirname "$2")"
ipa=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
xcodebuild -project "$proyek/LaskarAR.xcodeproj" -scheme LaskarAR -configuration Release -sdk iphoneos \
	-destination "generic/platform=iOS" -derivedDataPath "$RUNNER_TEMP/dd" -quiet \
	CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" CODE_SIGN_ENTITLEMENTS="" build
app="$RUNNER_TEMP/dd/Build/Products/Release-iphoneos/LaskarAR.app"

echo "== isi aplikasi"
du -sh "$app"
ls -la "$app"
lipo -info "$app/LaskarAR"
/usr/libexec/PlistBuddy -c "Print" "$app/Info.plist"
otool -L "$app/LaskarAR" | grep -E "Vision|AVFoundation|CoreMotion|CoreHaptics|Metal" || true
otool -l "$app/LaskarAR" | grep -A4 -E "LC_BUILD_VERSION" | head -6
[ "$(strings - "$app/LaskarAR" | grep -c -x "tiruPilih")" -gt 0 ]
[ -f "$app/LaskarAR.pck" ]
# mikrofon dan foto tidak dipakai, jadi keterangannya yang kosong dibuang
/usr/libexec/PlistBuddy -c "Delete :NSMicrophoneUsageDescription" -c "Delete :NSPhotoLibraryUsageDescription" "$app/Info.plist"
strip -Sx "$app/LaskarAR"
du -sh "$app/LaskarAR"

kerja=$(mktemp -d)
mkdir "$kerja/Payload"
cp -R "$app" "$kerja/Payload/"
rm -f "$ipa"
(cd "$kerja" && zip -qry -9 "$ipa" Payload)
ls -la "$ipa"
shasum -a 256 "$ipa"

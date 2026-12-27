#!/bin/bash
# Di Linux: mengubah permainan menjadi proyek Xcode dan paket uji.
# proyek.sh <folder Godot> <folder hasil>
set -euo pipefail
cd "$(dirname "$0")/../.."
alat=$(realpath "$1")
hasil=$(realpath -m "$2")
godot="$alat/godot"
mkdir -p "$hasil" ~/.local/share/godot/export_templates
ln -sfn "$alat/template" ~/.local/share/godot/export_templates/4.8.stable

rm -rf game/pustaka
cp -r ios/godot game/pustaka
# isi sementara, diganti pustaka asli di Mac
mkdir -p game/pustaka/laskar.xcframework/ios-arm64
printf '!<arch>\n' > game/pustaka/laskar.xcframework/ios-arm64/liblaskar.a

jalan() {
	echo "::group::$1"
	shift
	"$godot" --headless --path game "$@" 2>&1 | tee "$hasil/godot.log"
	echo "::endgroup::"
	# galat naskah atau ekspor harus menghentikan pembangunan
	if grep -nE "SCRIPT ERROR|Parse Error|Export failed|Project export for preset .* failed|Failed to export" "$hasil/godot.log"; then
		exit 1
	fi
}

jalan "Impor" --import
jalan "Proyek Xcode" --export-release "iOS" "$hasil/LaskarAR.ipa"
jalan "Paket uji" --export-pack "iOS uji" "$hasil/uji.pck"
rm "$hasil/godot.log"

echo "== hasil"
du -sh "$hasil"/* "$hasil"/LaskarAR/* | sort -h
grep -A3 -E "NSCamera|NSLocalNetwork|UISupportedInterfaceOrientations<|UIRequiredDevice|MinimumOS" "$hasil"/LaskarAR/LaskarAR-Info.plist
cat "$hasil"/LaskarAR/dummy.cpp | tail -30
grep -n "laskar.xcframework\|OTHER_LDFLAGS" "$hasil"/LaskarAR.xcodeproj/project.pbxproj
# HP dipegang mendatar dengan lubang pengisi daya di kanan, sama seperti kamera belakang dipasang
grep -A2 "UISupportedInterfaceOrientations<" "$hasil"/LaskarAR/LaskarAR-Info.plist | grep -q LandscapeRight

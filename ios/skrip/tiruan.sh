#!/bin/bash
# Di Mac Intel: menjalankan aplikasi di iPhone tiruan dengan rekaman kamera, lalu mempertemukannya
# dengan permainan yang bukan iPhone (berperan sebagai Android) dalam satu pertandingan.
# Mesin Godot resmi untuk iPhone tiruan hanya tersedia untuk prosesor Intel.
# tiruan.sh <folder proyek> <folder hasil>
set -euo pipefail
cd "$(dirname "$0")/../.."
proyek=$1
mkdir -p "$2"
hasil=$(cd "$2" && pwd)
paket=com.amaurystudios.laskar

xcodebuild -project "$proyek/LaskarAR.xcodeproj" -scheme LaskarAR -configuration Release -sdk iphonesimulator \
	-destination "generic/platform=iOS Simulator" -derivedDataPath "$RUNNER_TEMP/dd" -quiet \
	ARCHS=x86_64 VALID_ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO CODE_SIGN_ENTITLEMENTS="" build
app="$RUNNER_TEMP/dd/Build/Products/Release-iphonesimulator/LaskarAR.app"
cp "$proyek/uji.pck" "$app/LaskarAR.pck"

rekaman="$RUNNER_TEMP/rekaman"
mkdir -p "$rekaman"
unzip -qo ios/uji/rekaman.zip -d "$rekaman"
export SIMCTL_CHILD_LASKAR_TIRU="$rekaman"

hp=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
d = json.load(sys.stdin)["devices"]
a = [(k, x["name"], x["udid"]) for k in d if "iOS-" in k for x in d[k] if x["name"].startswith("iPhone")]
k = max(a, key=lambda x: [int(n) for n in x[0].split("iOS-")[1].split("-")])[0]
b = [x for x in a if x[0] == k]
p = ([x for x in b if x[1].endswith(" Pro")] or b)[-1]
print(p[2]); print("memakai", p[1], k, file=sys.stderr)')
xcrun simctl boot "$hp"
xcrun simctl bootstatus "$hp" -b
xcrun simctl install "$hp" "$app"

# iphone <nama> <batas detik> <argumen uji...>: menjalankan aplikasi dan menunggu sampai selesai
iphone() {
	local nama=$1 batas=$2
	shift 2
	xcrun simctl launch --console-pty --terminate-running-process "$hp" $paket \
		--rendering-method gl_compatibility --audio-driver Dummy -- "$@" "keluar=$hasil/" > "$hasil/$nama.log" 2>&1 &
	local pid=$! i=0
	while kill -0 $pid 2>/dev/null && [ $i -lt "$batas" ]; do
		sleep 1
		i=$((i + 1))
		[ $i -eq 12 ] && xcrun simctl io "$hp" screenshot "$hasil/layar_$nama.png" >/dev/null 2>&1 || true
	done
	if kill -0 $pid 2>/dev/null; then
		echo "LEWAT WAKTU $nama"
		xcrun simctl terminate "$hp" $paket || true
	fi
	wait $pid || true
	echo "== $nama ($i detik)"
	grep -aE "HASIL|UJI|USAI|LEMBAR|POTRET|ERROR|LaskarAR|OpenGL" "$hasil/$nama.log" | head -120 || true
}

iphone rekaman 240 uji=iphone

# Permainan yang sama di Mac, tanpa layar, sebagai lawan bukan iPhone
if [ ! -d "$RUNNER_TEMP/Godot.app" ]; then
	curl -fsSL --retry 5 -o "$RUNNER_TEMP/g.zip" https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_macos.universal.zip
	unzip -q "$RUNNER_TEMP/g.zip" -d "$RUNNER_TEMP"
fi
lawan() {
	"$RUNNER_TEMP/Godot.app/Contents/MacOS/Godot" --headless --main-pack "$proyek/uji.pck" -- "$@" "keluar=$hasil/" > "$hasil/$nama_lawan.log" 2>&1 &
	pid_lawan=$!
}
tunggu_lawan() {
	local i=0
	while kill -0 $pid_lawan 2>/dev/null && [ $i -lt 30 ]; do sleep 1; i=$((i + 1)); done
	kill $pid_lawan 2>/dev/null || true
	echo "== $nama_lawan"
	grep -aE "HASIL|UJI|USAI" "$hasil/$nama_lawan.log" || true
}

nama_lawan=lawan_tuan
lawan uji=lawan ke=0 n=2 mode=tim port=25567 simpan=l0 sabar=90000
iphone iphone_tamu 260 uji=lawan ke=1 n=2 mode=tim port=25567 simpan=l1 cari=1
tunggu_lawan

nama_lawan=lawan_tamu
lawan uji=temu ke=1 siar=1 port=25667 simpan=l1
iphone iphone_tuan 60 uji=temu ke=0 port=25667 simpan=l0
tunggu_lawan

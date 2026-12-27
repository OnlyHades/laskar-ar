#!/bin/bash
# Di Mac: menyusun pustaka iPhone dan memasangnya ke proyek Xcode.
# pustaka.sh <arm64|x86_64> <tiruan: yes|no> <folder proyek>
set -euo pipefail
cd "$(dirname "$0")/.."
cip=$1
tiruan=$2
proyek=$3
kunci=7d69bf214ce5f4bd2a75ce9047f606bdd536e679

if [ ! -d godot-cpp/src ]; then
	rm -rf godot-cpp && mkdir godot-cpp
	curl -fsSL --retry 5 "https://github.com/godotengine/godot-cpp/archive/$kunci.tar.gz" | tar xz --strip-components 1 -C godot-cpp
fi
python3 -m venv "$RUNNER_TEMP/scons"
"$RUNNER_TEMP/scons/bin/pip" install -q scons==4.9.1
"$RUNNER_TEMP/scons/bin/scons" -j"$(sysctl -n hw.ncpu)" platform=ios arch="$cip" ios_simulator="$tiruan" ios_min_version=15.0 \
	target=template_release build_profile="$PWD/profil.json" verbose=no

akhir=.ios.template_release.$cip
[ "$tiruan" = yes ] && akhir=$akhir.simulator
libtool -static -no_warning_for_no_symbols -o bangun/liblaskar.a "bangun/liblaskar$akhir.a" "godot-cpp/bin/libgodot-cpp$akhir.a"
lipo -info bangun/liblaskar.a
rm -rf bangun/laskar.xcframework
xcodebuild -create-xcframework -library bangun/liblaskar.a -output bangun/laskar.xcframework

tuju="$proyek/LaskarAR/dylibs/pustaka/laskar.xcframework"
[ -d "$tuju" ]
rm -rf "$tuju"
cp -R bangun/laskar.xcframework "$tuju"

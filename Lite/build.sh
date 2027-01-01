#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tools=${TOOLS:-${ANDROID_HOME}/build-tools/35.0.0}
platform=${PLATFORM:-${ANDROID_HOME}/platforms/android-35/android.jar}
mkdir -p out/classes out/assets
python3 ../Art/unpack.py
python3 bake.py
cp ../Art/Materials/{pavers.jpg,road.jpg,plaster.jpg,signs.jpg,foliage.webp,street.rgb} out/assets/
cp ../Art/Materials/{Hoi,Mai,Nang,Ngo}.png ../Art/{hanoi,blocks,starts}.dat out/assets/
cp post.vert post.frag lights.vert lights.frag street.vert street.frag sky.vert sky.frag ../Assets/Resources/cover.png out/assets/
if [[ -n "${ECJ:-}" ]]; then
  java -jar "$ECJ" -8 -proc:none -encoding UTF-8 -bootclasspath "$platform" -d out/classes *.java
else
  javac --release 8 -encoding UTF-8 -classpath "$platform" -d out/classes *.java
fi
"$tools/d8" --min-api 30 --lib "$platform" --output out out/classes/vn/phoho/lite/*.class
"$tools/aapt" package -f -0 dat -M AndroidManifest.xml -S res -A out/assets -I "$platform" -F out/raw.apk
(cd out; "$tools/aapt" add raw.apk classes.dex)
"$tools/zipalign" -f 4 out/raw.apk out/aligned.apk
keystore=${PHOHO_KEYSTORE:-out/debug.jks}
if [[ -n "${PHOHO_KEYSTORE:-}" && ! -s "$keystore" ]]; then
  echo "Missing signing key" >&2
  exit 1
fi
if [[ ! -f "$keystore" ]]; then
  keytool -genkeypair -keystore "$keystore" -alias lite -dname "CN=Pho Ho Lite Test" -keyalg RSA -keysize 2048 -validity 3650 -storepass android -keypass android
fi
"$tools/apksigner" sign --ks "$keystore" --ks-pass pass:android --out out/PhoHo-Lite.apk out/aligned.apk
"$tools/apksigner" verify --verbose out/PhoHo-Lite.apk
"$tools/aapt" dump badging out/PhoHo-Lite.apk

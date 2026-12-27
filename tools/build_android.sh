#!/usr/bin/env bash
# Builds build/android/TVPLAY-WILD-RUN-0.1.apk (Git Bash on Windows, or Linux).
# Env: GODOT (editor binary), ANDROID_HOME, JAVA_HOME (JDK 17+),
#      TVPLAY_KEYSTORE / TVPLAY_KEY_ALIAS / TVPLAY_KEY_PASS (optional).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
ANDROID_HOME="${ANDROID_HOME:?set ANDROID_HOME to your Android SDK folder}"
JAVA_HOME="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")}"

VER="$("$GODOT" --version | cut -d. -f1-4 | sed 's/\.official.*//')"   # e.g. 4.7.1.stable
case "$(uname -s)" in
  MINGW*|MSYS*) DATA="$APPDATA/Godot"; CONF="$APPDATA/Godot" ;;
  *) DATA="$HOME/.local/share/godot"; CONF="$HOME/.config/godot" ;;
esac
TPL="$DATA/export_templates/$VER"
[ -f "$TPL/android_source.zip" ] || { echo "Missing export templates in $TPL (Editor > Manage Export Templates)"; exit 1; }

# Keystore: keep the same file between builds, or the TV will refuse updates.
KS="${TVPLAY_KEYSTORE:-$HOME/.tvplay/tvplay.keystore}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KS"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${TVPLAY_KEY_ALIAS:-tvplay}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${TVPLAY_KEY_PASS:-tvplay-sideload}"
if [ ! -f "$KS" ]; then
  mkdir -p "$(dirname "$KS")"
  "$JAVA_HOME/bin/keytool" -genkeypair -keystore "$KS" -alias "$GODOT_ANDROID_KEYSTORE_RELEASE_USER" \
    -storepass "$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD" -keypass "$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD" \
    -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=TVPLAY sideload"
  echo "Created signing key $KS - back it up."
fi

# Point Godot at the SDK and JDK if the editor has not been configured yet.
SETTINGS="$CONF/editor_settings-${VER%.*.*}.tres"
[ -f "$SETTINGS" ] || SETTINGS="$CONF/editor_settings-$(echo "$VER" | cut -d. -f1,2).tres"
mkdir -p "$CONF"
[ -f "$SETTINGS" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$SETTINGS"
W() { if command -v cygpath >/dev/null; then cygpath -m "$1"; else echo "$1"; fi; }
sed -i '/^export\/android\/\(android\|java\)_sdk_path/d' "$SETTINGS"
printf 'export/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$(W "$ANDROID_HOME")" "$(W "$JAVA_HOME")" >> "$SETTINGS"

# Install the Gradle build template and apply the Android TV changes.
rm -rf android/build
mkdir -p android/build
unzip -q "$TPL/android_source.zip" -d android/build
touch android/build/.gdignore
printf '%s\n' "$VER" > android/.build_version
cp android_custom/java/GodotApp.java android/build/src/main/java/com/godot/game/GodotApp.java
mkdir -p android/build/res/drawable-xhdpi
cp android_custom/res/drawable-xhdpi/tv_banner.png android/build/res/drawable-xhdpi/
MANIFEST=android/build/src/main/AndroidManifest.xml
sed -i 's|android:icon="@mipmap/icon"|android:icon="@mipmap/icon"\n        android:banner="@drawable/tv_banner"|' "$MANIFEST"
sed -i 's|<application|<uses-feature android:name="android.software.leanback" android:required="false" />\n    <uses-feature android:name="android.hardware.touchscreen" android:required="false" />\n    <uses-feature android:name="android.hardware.gamepad" android:required="false" />\n\n    <application|' "$MANIFEST"

mkdir -p build/android
APK=build/android/TVPLAY-WILD-RUN-0.1.apk
rm -f "$APK"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Android TV" "$APK"
[ -s "$APK" ] || { echo "Export failed: no APK"; exit 1; }
BT="$(ls -d "$ANDROID_HOME"/build-tools/*/ | sort -V | tail -1)"
if command -v cygpath >/dev/null; then "$BT/apksigner.bat" verify "$APK"; else "$BT/apksigner" verify "$APK"; fi
ls -lh "$APK"

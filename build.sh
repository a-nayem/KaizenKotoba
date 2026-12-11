#!/usr/bin/env bash
# Build Kaizen Kotoba on Arch / Omarchy. Run from anywhere: ./build.sh [--install] [--release]
#   (no flags)  build the debug APK and copy it next to this script
#   --install   also install it on a USB or wifi connected phone through adb
#   --release   build the release APK (signed only if KEYSTORE_FILE and related variables are set)
set -euo pipefail

cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"

INSTALL=0
TASK=assembleDebug
VARIANT=debug
for arg in "$@"; do
  case "$arg" in
    --install) INSTALL=1 ;;
    --release) TASK=assembleRelease; VARIANT=release ;;
    -h|--help) sed -n '2,5p' build.sh; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

say() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
die() { printf '\n\033[1;31mError: %s\033[0m\n' "$*" >&2; exit 1; }

# 1. Java 17 to 21 (AGP 8.5 and Gradle 8.7 support this range)
java_major() { "$1" -version 2>&1 | sed -n '1s/.*version "\([0-9]*\).*/\1/p'; }
find_java_home() {
  local d
  for d in "${JAVA_HOME:-}" /usr/lib/jvm/java-17-openjdk /usr/lib/jvm/java-21-openjdk /usr/lib/jvm/default; do
    [ -n "$d" ] && [ -x "$d/bin/java" ] || continue
    local v; v=$(java_major "$d/bin/java")
    if [ "${v:-0}" -ge 17 ] && [ "${v:-0}" -le 21 ]; then echo "$d"; return 0; fi
  done
  return 1
}
if ! JAVA_HOME=$(find_java_home); then
  say "No JDK 17 to 21 found. Installing jdk17-openjdk (needs sudo)"
  sudo pacman -S --needed --noconfirm jdk17-openjdk
  JAVA_HOME=$(find_java_home) || die "JDK install did not produce a usable Java."
fi
export JAVA_HOME PATH="$JAVA_HOME/bin:$PATH"
echo "Java: $(java_major "$JAVA_HOME/bin/java") at $JAVA_HOME"

# 2. Android SDK (downloaded once into ~/Android/Sdk)
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
SDKM="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
if [ ! -x "$SDKM" ]; then
  say "Installing Android command line tools into $ANDROID_HOME"
  command -v curl >/dev/null && command -v unzip >/dev/null || sudo pacman -S --needed --noconfirm curl unzip
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  curl -fL -o "$tmp/cmdtools.zip" https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
  unzip -q "$tmp/cmdtools.zip" -d "$tmp"
  mkdir -p "$ANDROID_HOME/cmdline-tools"
  rm -rf "$ANDROID_HOME/cmdline-tools/latest"
  mv "$tmp/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"
fi
if [ ! -d "$ANDROID_HOME/platforms/android-34" ] || [ ! -d "$ANDROID_HOME/build-tools/34.0.0" ] || [ ! -d "$ANDROID_HOME/platform-tools" ]; then
  say "Installing SDK platform 34, build tools and platform tools"
  yes | "$SDKM" --licenses >/dev/null 2>&1 || true
  "$SDKM" "platform-tools" "platforms;android-34" "build-tools;34.0.0"
fi
printf 'sdk.dir=%s\n' "$ANDROID_HOME" > local.properties

# 3. Build
chmod +x gradlew
say "Building $VARIANT APK (the first run downloads Gradle and dependencies, so it takes a few minutes)"
./gradlew "$TASK" --console=plain

APK=$(ls -t app/build/outputs/apk/"$VARIANT"/*.apk | head -1)
OUT="KaizenKotoba-$VARIANT.apk"
cp "$APK" "$OUT"
say "Done: $PWD/$OUT ($(du -h "$OUT" | cut -f1))"
[ "$VARIANT" = release ] && [ -z "${KEYSTORE_FILE:-}" ] && echo "Note: this release APK is unsigned, so phones will refuse to install it. Use the debug build for testing."

# 4. Optional install on the phone
if [ "$INSTALL" = 1 ]; then
  ADB="$ANDROID_HOME/platform-tools/adb"
  say "Installing on phone"
  "$ADB" start-server >/dev/null
  if ! "$ADB" devices | awk 'NR>1 && $2=="device"' | grep -q .; then
    die "No phone found. Enable Developer options and USB debugging, plug it in and accept the prompt on the phone."
  fi
  "$ADB" install -r "$OUT"
  echo "Installed. Long-press the home screen, open Widgets and add Kaizen Kotoba."
fi

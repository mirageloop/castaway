#!/usr/bin/env bash
# Build a signed release APK and check its signature.
#   scripts/release.sh             build only
#   scripts/release.sh --publish   then send it to kraal's F-Droid repo
# The version code is minutes since the Unix epoch, so each build is newer than the last.
set -euo pipefail
cd "$(dirname "$0")/.."

code=$(( $(date +%s) / 60 ))
name=$(git describe --tags --match 'v*' --dirty 2>/dev/null | sed 's/^v//' || true)
name=${name:-0.1.0-$(git rev-parse --short HEAD 2>/dev/null || echo dev)}

./gradlew :app:assembleRelease "-Pcastkeeper.versionCode=$code" "-Pcastkeeper.versionName=$name"

apk=app/build/outputs/apk/release/app-release.apk
[[ -f $apk ]] || { echo "No signed APK: is ~/.config/castkeeper/signing.properties there?" >&2; exit 1; }
"$ANDROID_HOME/build-tools/36.0.0/apksigner" verify --print-certs "$apk"
echo "$apk  versionCode=$code versionName=$name"

if [[ ${1:-} == --publish ]]; then kraal apk publish "$apk"; fi

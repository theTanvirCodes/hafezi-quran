#!/bin/bash
# Builds the Android app for others and signs it with the permanent key, which is kept outside the
# repository. Set HAFEZI_QURAN_KEY to its folder if it is not in the usual place.
set -euo pipefail
cd "$(dirname "$0")"
key="${HAFEZI_QURAN_KEY:-$HOME/Projects/hafezi-quran-signing}"
tools="$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)"
./gradlew "$@" :app:testDebugUnitTest :app:assembleRelease
"$tools/apksigner" sign --ks "$key/hafezi-quran.jks" --ks-pass "file:$key/password.txt" \
    --out HafeziQuran-Android.apk app/build/outputs/apk/release/app-release-unsigned.apk
rm -f HafeziQuran-Android.apk.idsig
echo "Created android/HafeziQuran-Android.apk"

#!/usr/bin/env bash
set -euo pipefail
# Generate the official Flutter Android host when not yet checked into source.
if [[ ! -f android/gradlew ]]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  flutter create --no-pub --platforms=android --org vn.vieday --project-name app "$tmp/host"
  cp -a "$tmp/host/android/." android/
  sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 26/' android/app/build.gradle.kts
  sed -i 's/android:label="app"/android:label="VieDay"/' android/app/src/main/AndroidManifest.xml
fi

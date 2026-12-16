#!/usr/bin/env bash
set -euo pipefail
flutter pub get
if [[ -f android/gradlew ]]; then
  python3 scripts/patch-android-deps.py
fi
dart run build_runner build --delete-conflicting-outputs

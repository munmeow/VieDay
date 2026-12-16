#!/usr/bin/env bash
set -euo pipefail
FLUTTER_VERSION=3.38.5
SDK="${TMPDIR:-/tmp}/vieday-flutter-$FLUTTER_VERSION"
if [[ ! -x "$SDK/bin/flutter" ]]; then
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$SDK"
fi
export PATH="$SDK/bin:$PATH"
flutter --version
flutter config --no-analytics
bash scripts/prepare.sh
bash scripts/prepare-web.sh
flutter build web --release --pwa-strategy=none --no-web-resources-cdn

python3 scripts/offline-web.py

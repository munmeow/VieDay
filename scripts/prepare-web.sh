#!/usr/bin/env bash
set -euo pipefail
# Drift 2.28.2 release supplies compatible SQLite WASM; compile worker from resolved source.
curl --fail --location --retry 3 --silent --show-error   https://github.com/simolus3/drift/releases/download/drift-2.28.2/sqlite3.wasm   -o web/sqlite3.wasm
test -s web/sqlite3.wasm
dart compile js -O4 web/drift_worker.dart -o web/drift_worker.dart.js

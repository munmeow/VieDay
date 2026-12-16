#!/usr/bin/env bash
set -euo pipefail
# Match the SQLite WASM asset to the installed sqlite3 package.
SQLITE_VERSION=$(awk '/^  sqlite3:$/{found=1;next} found && /^  [^ ]/{exit} found && /version:/{gsub(/"/,"",$2); print $2; exit}' pubspec.lock)
[[ "$SQLITE_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
curl --fail --location --retry 3 --silent --show-error \
  "https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-${SQLITE_VERSION}/sqlite3.wasm" \
  -o web/sqlite3.wasm
test -s web/sqlite3.wasm
# Validate the magic bytes before compiling the matching Drift worker.
test "$(od -An -tx1 -N4 web/sqlite3.wasm | tr -d ' \n')" = "0061736d"
dart compile js -O4 web/drift_worker.dart -o web/drift_worker.dart.js

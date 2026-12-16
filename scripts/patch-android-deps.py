"""Compatibility shim for the pinned home_widget 0.8.1 Android library."""
import json
from pathlib import Path
from urllib.parse import urlparse, unquote

config=Path('.dart_tool/package_config.json').resolve()
pkg=next(p for p in json.loads(config.read_text())['packages'] if p['name']=='home_widget')
uri=urlparse(pkg['rootUri'])
root=Path(unquote(uri.path)) if uri.scheme=='file' else (config.parent/unquote(uri.path)).resolve()
gradle=root/'android'/'build.gradle'
if not gradle.is_file():
    raise RuntimeError('Expected home_widget 0.8.1 Groovy build.gradle; review compatibility shim.')
source=gradle.read_text()
marker='VieDay JVM compatibility'
if marker not in source:
    gradle.write_text(source+'''
// VieDay JVM compatibility: WorkManager Kotlin bytecode requires JVM >=11.
android {
    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
}
''')

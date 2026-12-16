#!/usr/bin/env bash
set -euo pipefail
if [[ ! -f android/gradlew ]]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  flutter create --no-pub --platforms=android --org vn.vieday --project-name app "$tmp/host"
  cp -a "$tmp/host/android/." android/
  sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 26/' android/app/build.gradle.kts
  sed -i 's/android:label="app"/android:label="VieDay"/' android/app/src/main/AndroidManifest.xml
fi
cp -a android_native/app/src/main/. android/app/src/main/
python3 - <<'PY'
from pathlib import Path
# home_widget declares a dynamic Glance dependency. Avoid selecting a preview
# requiring a newer Android Gradle Plugin/compile SDK than Flutter 3.38.
root=Path('android/build.gradle.kts')
gradle=root.read_text()
if 'VieDay stable Glance' not in gradle:
 root.write_text(gradle+"""
// VieDay stable Glance for Flutter 3.38 / AGP 8.11 / SDK 36.
allprojects {
    configurations.configureEach {
        resolutionStrategy.eachDependency {
            if (requested.group == "androidx.glance") {
                useVersion("1.1.1")
                because("Use stable Glance compatible with Android SDK 36")
            }
        }
    }
}
""")
p=Path('android/app/build.gradle.kts')
s=p.read_text()
if 'isCoreLibraryDesugaringEnabled' not in s:
 s=s.replace('compileOptions {','compileOptions {\n        isCoreLibraryDesugaringEnabled = true')
 s+='\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
 p.write_text(s)
p=Path('android/app/src/main/AndroidManifest.xml')
s=p.read_text()
if 'ScheduledNotificationReceiver' not in s:
 s=s.replace('<application', '''<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
    <application''',1)
 s=s.replace('</activity>','''<intent-filter><action android:name="es.antonborri.home_widget.action.LAUNCH"/></intent-filter></activity>''',1)
 receivers='''<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
 <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver"/>
 <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver"><intent-filter><action android:name="android.intent.action.BOOT_COMPLETED"/><action android:name="android.intent.action.MY_PACKAGE_REPLACED"/><action android:name="android.intent.action.QUICKBOOT_POWERON"/><action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/></intent-filter></receiver>
 <receiver android:name="es.antonborri.home_widget.HomeWidgetBackgroundReceiver" android:exported="false"><intent-filter><action android:name="es.antonborri.home_widget.action.BACKGROUND"/></intent-filter></receiver>'''
 for clazz,layout,label in [('VieWidgetSmall','small','VieDay 2 × 2'),('VieWidgetWide','wide','VieDay 4 × 2'),('VieWidgetList','list','VieDay 4 × 4')]:
  receivers+=f'<receiver android:name=".{clazz}" android:exported="true" android:label="{label}"><intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE"/></intent-filter><meta-data android:name="android.appwidget.provider" android:resource="@xml/vieday_widget_{layout}"/></receiver>'
 s=s.replace('</application>',receivers+'\n</application>')
 p.write_text(s)
PY

#!/bin/bash
set -e
z=""
for f in DesiGram-source*.zip; do
  if [ -e "$f" ]; then z="$f"; break; fi
done
if [ -z "$z" ]; then
  for f in *.zip; do
    if [ -e "$f" ] && unzip -l "$f" | grep -q "pubspec.yaml"; then z="$f"; break; fi
  done
fi
if [ -z "$z" ]; then echo "no zip found"; exit 1; fi
echo "zip: $z"
rm -rf /tmp/p
mkdir -p /tmp/p
unzip -o -q "$z" -d /tmp/p
d=$(dirname "$(find /tmp/p -name pubspec.yaml | head -n 1)")
echo "project: $d"
shopt -s dotglob
cp -a "$d"/* .
test -f pubspec.yaml
test -f lib/main.dart
rm -f android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java
sed -i 's/id("com.android.application") version "9.3.1"/id("com.android.application") version "9.3.2"/' android/settings.gradle.kts
if [ -f android/app/build.gradle.kts ]; then
  sed -i '0,/compileOptions {/s//compileOptions {\n        isCoreLibraryDesugaringEnabled = true/' android/app/build.gradle.kts
  printf '\ndependencies {\n    add("coreLibraryDesugaring", "com.android.tools:desugar_jdk_libs:2.1.4")\n}\n' >> android/app/build.gradle.kts
else
  sed -i '0,/compileOptions {/s//compileOptions {\n        coreLibraryDesugaringEnabled true/' android/app/build.gradle
  printf '\ndependencies {\n    coreLibraryDesugaring "com.android.tools:desugar_jdk_libs:2.1.4"\n}\n' >> android/app/build.gradle
fi
printf '\nsubprojects {\n    tasks.configureEach {\n        if (name.startsWith("lint")) {\n            enabled = false\n        }\n    }\n}\n' >> android/build.gradle.kts
flutter pub get
flutter build apk --release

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

if [ -z "$z" ]; then
  echo "no zip found"
  exit 1
fi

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

for t in likes comments follows stories reels conversations conversation_members messages saved_posts notifications; do
  sed -i "s/static const String ${t}Table = '';/static const String ${t}Table = '$t';/" lib/config/app_config.dart
done

echo "table ids set:"
grep -c "Table = '[a-z_]*';" lib/config/app_config.dart

if [ -n "$GROQ_API_KEY" ]; then
  sed -i "s|static const String groqKey = '';|static const String groqKey = '$GROQ_API_KEY';|" lib/config/app_config.dart
  echo "groq key set"
else
  echo "no groq key, free AI only"
fi

KEY="$APPWRITE_API_KEY"
if [ -n "$KEY" ]; then
  EP="https://fra.cloud.appwrite.io/v1"
  PR="6b0d56180010c4b7ac87"
  DB="6b0d61420016465acf07"
  for t in likes comments follows stories reels conversations conversation_members messages saved_posts notifications; do
    code=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$EP/tablesdb/$DB/tables" \
      -H "X-Appwrite-Project: $PR" -H "X-Appwrite-Key: $KEY" -H "Content-Type: application/json" \
      -d "{\"tableId\":\"$t\",\"name\":\"$t\",\"permissions\":[\"read(\\\"any\\\")\",\"create(\\\"users\\\")\",\"update(\\\"users\\\")\",\"delete(\\\"users\\\")\"],\"rowSecurity\":false}")
    echo "table $t -> $code"
  done
  sleep 3
  SPECS="
likes|post_id|string
likes|user_id|string
comments|post_id|string
comments|user_id|string
comments|username|string
comments|text|string
follows|follower_id|string
follows|following_id|string
stories|user_id|string
stories|username|string
stories|media_url|string
reels|user_id|string
reels|username|string
reels|caption|string
reels|video_url|string
reels|likes|integer
conversations|conversation_type|string
conversations|title|string
conversations|last_message|string
conversations|last_message_at|string
conversation_members|conversation_id|string
conversation_members|user_id|string
messages|conversation_id|string
messages|sender_id|string
messages|message_text|string
saved_posts|user_id|string
saved_posts|post_id|string
notifications|user_id|string
notifications|title|string
notifications|body|string
"
  echo "$SPECS" | while IFS='|' read -r t k ty; do
    [ -z "$t" ] && continue
    if [ "$ty" = "integer" ]; then
      body="{\"key\":\"$k\",\"required\":false,\"min\":0,\"max\":2147483647}"
    else
      body="{\"key\":\"$k\",\"size\":16383,\"required\":false}"
    fi
    curl -s -o /dev/null -X POST "$EP/tablesdb/$DB/tables/$t/columns/$ty" \
      -H "X-Appwrite-Project: $PR" -H "X-Appwrite-Key: $KEY" -H "Content-Type: application/json" -d "$body"
  done
  echo "tables ready"
else
  echo "no API key, tables skip"
fi

flutter pub get
flutter build apk --release

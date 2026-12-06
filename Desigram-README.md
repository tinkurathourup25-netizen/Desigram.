DesiGram — Apna App, Apni Bhasha, Apna Paisa
Owner: Tinku Rathour, Agra
A Flutter + Appwrite social app: feed, stories, reels, chat, Desi AI, creator wallet.
This repo builds a release APK on GitHub Actions (see .github/workflows/build-android.yml).
1. Build the APK (no Android Studio needed)
1.
Push this project to your GitHub repo (desigram-app-2026), keeping the
   .github/workflows/build-android.yml file.
2.
Open the repo → Actions tab → Build DesiGram Android APK → Run workflow.
3.
Wait ~5 minutes. Open the finished run and download the DesiGram-APK artifact.
4.
Unzip it — DesiGram-1.0.0+<run>.apk installs on any Android 6+ phone
   (allow "Install from unknown sources").
The APK is signed with a debug key, which is fine for testing and sharing.
For Play Store you need your own keystore (section 5).
2. What is wired up already
Area
Status
Login / Signup (Appwrite Account)
live
Users table read + write
live
Feed from Posts table
live
Create post with photo upload to Storage bucket
live
Likes (counter on post + likes table when configured)
live
Stories / Reels / Comments / Chat / Wallet
UI ready, switches on when the table IDs are filled in
Desi AI
on-device Hinglish assistant, works offline
Profile, Search, Notifications, Owner footer
live
Everything points at:
•
Endpoint https://fra.cloud.appwrite.io/v1
•
Project 6b0d56180010c4b7ac87
•
Database 6b0d61420016465acf07
•
Users 6b0d6199002f90c6a10a, Posts 6b0d69ba0009da3c6b19, Bucket 6b0d6d6600350633e845
3. Turn on the modules that need table IDs
Open lib/config/app_config.dart. The IDs at the top are filled in. The block
marked PASTE THE REAL IDs is empty, because those tables were created in the
console but their IDs were never recorded.
Either paste each ID from Appwrite Console → Databases → DesigramDB → table → Settings,
or let the setup script create the tables and print the IDs for you:
bash
APPWRITE_API_KEY=your_server_key python3 tools/setup_appwrite.py
The script creates: likes, comments, follows, stories, reels, conversations,
messages, saved_posts, notifications, wallet_ledger, payouts — with the columns
the app expects — then prints a Dart snippet to paste into app_config.dart.
Until an ID is filled in, that screen shows its demo content with a DEMO
chip instead of breaking. Nothing crashes.
4. Appwrite permissions checklist
For each table, set row-level permissions in the console:
•
users — read: any, update/delete: the user who owns the row
•
posts — read: any, create/update/delete: users
•
likes, comments, follows — read: any, create: users, delete: users
•
stories, reels — read: any, create: users
•
conversations, messages — read: users, create: users
•
wallet_ledger, payouts — read/update: users (keep writes to your backend)
Storage bucket 6b0d6d6600350633e845: allow read for any, create for users,
max file size at least 10 MB, image + video mime types.
5. Signed release for Play Store
bash
keytool -genkey -v -keystore desigram-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias desigram
Then add these to android/key.properties (never commit it):
code
storePassword=...
keyPassword=...
keyAlias=desigram
storeFile=../desigram-release.jks
and wire signingConfigs.release in android/app/build.gradle.kts.
Bump version: in pubspec.yaml for every upload.
6. Run locally
bash
flutter pub get
flutter run                 # debug on a connected phone
flutter build apk --release # release APK
flutter analyze
flutter test
7. Known limits
•
Desi AI is an offline rule engine. It answers caption / hashtag / growth /
  monetization questions. Real image, video or open-ended chat needs your own
  backend endpoint — never put a provider API key inside the APK.
•
Monetization unlocks at 1,000 followers. The wallet reads
  wallet_ledger; payouts are requests only. No payment gateway is connected.
•
No push notifications yet — Appwrite Messaging or FCM would be the next step.
•
Reels need a `video_url` pointing at an mp4; the demo reels use public
  sample clips.
8. Project layout
code
lib/
  config/app_config.dart      all Appwrite IDs in one place
  core/theme.dart             brand colours and gradients
  core/ui.dart                shared widgets (header, cards, avatar, footer)
  data/demo_data.dart         sample content for unconfigured tables
  models/models.dart          Post, Reel, Story, ChatMessage, WalletEntry
  services/app_service.dart   auth, tables, storage, likes, chat, wallet
  screens/                    auth, home, create, reels, search, profile,
                              chat, ai, wallet, notifications
tools/setup_appwrite.py       creates the missing tables + prints their IDs
.github/workflows/            APK build

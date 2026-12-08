# CookMates 🍳

Flutter + Firebase app: find recipes (live **TheMealDB** API), scan an ingredient with
**on-device ML Kit**, save favourites, **chat in real time**, and **video-call** a friend while cooking.

## Team
Mobile Programming (Flutter & Dart) - Alexandria National University, Faculty of Computer and Information

| Name | ID |
|---|---|
| Fares Ahmed | 2405404 |
| Engy Mohamed | 2405135 |
| Fatma Abdelrahman | 2405148 |
| Bishoy Magdy | 2405128 |
| Yahya Mohammed | 2405144 |

## Requirement checklist
| Requirement | Where |
|---|---|
| Multi-screen UI + animations | `lib/screens/` (Login, Recipes, Detail, Scan, Favorites, Chats, Chat, Call, Profile) |
| Modular folders | `lib/models`, `lib/services`, `lib/screens`, `lib/widgets`, `lib/providers` |
| Firebase Auth / Firestore (images stored as compressed Base64 in Firestore because Firebase Storage needs the paid Blaze plan) | `auth_service.dart`, `firestore_service.dart`, `image_service.dart` |
| Live API (Dio, typed `fromJson`, loading/empty/timeout/offline + Retry) | `meal_api_service.dart`, `meals_provider.dart`, `state_views.dart` |
| State management (Provider) + responsive | `lib/providers/`, `LayoutBuilder` grid |
| BONUS Real-time chat (read receipts, media) | `chat_service.dart`, `chat_screen.dart` |
| BONUS Video calling | `call_screen.dart` (Agora) |
| Security rules + offline persistence (free parts of the advanced-Firebase bonus; Cloud Functions/FCM postponed) | `firestore.rules`, `main.dart` |
| BONUS On-device ML | `ml_service.dart`, `scan_screen.dart` (ML Kit Image Labeling) |
| BONUS Innovative feature | Scan an ingredient -> AI label -> recipes from the live API |

## Setup
1. Install Flutter (3.22+), Node 20, and the Firebase CLI: `npm i -g firebase-tools`, `dart pub global activate flutterfire_cli`.
2. Create a Firebase project. Enable **Authentication -> Email/Password** and **Firestore** (Spark plan is enough).
3. In this folder run `flutterfire configure` -> generates `lib/firebase_options.dart` and `google-services.json`.
4. Create a free project at https://console.agora.io (testing mode), copy the **App ID** into `lib/config/secrets.dart`.
5. Android: in `android/app/build.gradle` set `minSdkVersion 23` and add to `android/app/src/main/AndroidManifest.xml`:
   ```xml
   <uses-permission android:name="android.permission.INTERNET"/>
   <uses-permission android:name="android.permission.CAMERA"/>
   <uses-permission android:name="android.permission.RECORD_AUDIO"/>
   <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
   ```
6. Deploy rules: `firebase deploy --only firestore:rules`
7. Run: `flutter pub get && flutter run`  |  APK: `flutter build apk --release`

> `google-services.json`, `firebase_options.dart` and `secrets.dart` are in `.gitignore` - never commit keys.

# release-platform memory
Short, dated facts. Correct or delete wrong entries.

- 2026-11-26 Version in pubspec: 1.0.3+1. Local Flutter 3.47.6 on Windows (no iOS builds here).
- 2026-11-26 Firebase project `race-control-01-2026`; config in `android/app/google-services.json`, `lib/backend/firebase/firebase_config.dart`.
- 2026-11-26 Branches: `flutterflow` = FlutterFlow export branch; `migration_to_flutter` = working branch.
- 2026-11-26 `dropdown_button2` is pinned to a FlutterFlow git fork in pubspec.
- 2026-11-27 Standard Flutter `.gitignore` added (ignores ios/Pods, build/, keystores, key.properties, .env). `ios/Podfile.lock` is not tracked yet — commit it after the first `pod install` on the Mac.
- 2026-11-27 iOS workflow: code is changed on Windows; user pulls `migration_to_flutter` on their Mac and builds/signs in Xcode.
- 2026-11-27 Toolchain on Windows PC: Flutter = FlutterFlow-bundled SDK at AppData\Roaming\FlutterFlow\flutterflow\flutter (channel "user-branch"); Android SDK 34 (app needs 36), licences not accepted; JDK 11 on PATH (AGP 8.11.1 needs 17+); emulator `Pixel_6_API_Test`; Node 22, Firebase CLI 14.15.2, Supabase CLI 2.101.0; no Docker. android/app/build.gradle: compileSdk 36, Java/Kotlin target 1.8.
- 2026-11-27 Env config is hard-coded: Supabase URL/key in lib/backend/supabase/supabase.dart, Firebase options in lib/backend/firebase/firebase_config.dart + google-services.json. Local runs therefore hit PROD (task E4).
- 2026-11-27 Official Flutter git clone exists at C:\Installation\flutter (stable branch, was 3.35.7, not on PATH). Plan: checkout tag 3.47.6 and use it instead of FlutterFlow's SDK. Latest stable on 2026-11-27: 3.50.1 (upgrade later, deliberately).
- 2026-11-27 E1/E2 done: Flutter 3.47.6 from C:\Installation\flutter (tag checkout → doctor shows harmless "unknown channel [user-branch]"); Android SDK at %LOCALAPPDATA%\Android\sdk now has platform 36 + build-tools 36.0.0, doctor clean otherwise. No Android Studio installed (SDK + cmdline-tools only). Only emulator system image: android-30 google_apis (AVDs Pixel_6_API_Test, Nexus_10_API_30). Unused extra SDK at C:\Program Files (x86)\Android\android-sdk (likely Visual Studio); extra JDKs 11 and 19 unused.

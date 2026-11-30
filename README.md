# Prism Breaker

Prism Breaker is a 20-level Android arcade game built with Flutter 3.50.1 and Dart 3.14. Drag to aim, tap to launch, and clear every destructible brick in three attempts. Strong bricks have three hit markers. Steel bricks remain on the board. Gold prism bricks widen the paddle for 14 seconds of active play.

## Open and run

1. Extract the source ZIP. Open the `brick_breaker` folder in VS Code with the Flutter extension, or in Android Studio with the Flutter and Dart plugins.
2. Install Flutter stable 3.50.1 or compatible, JDK 17 or later, Android SDK Platform 36 or later, platform tools, and the side-by-side NDK requested by Flutter. Accept SDK licenses with `flutter doctor --android-licenses`.
3. Connect an Android phone with USB debugging enabled or start an Android emulator. Run these commands from the project root.

```sh
flutter doctor
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --debug
```

The debug output is `build/app/outputs/flutter-apk/app-debug.apk`. Initial development setup can require internet access for packages and Gradle artifacts. The installed game can be played offline.

## Project layout

- `lib/game/engine.dart` implements fixed-step simulation and swept circle collision detection.
- `lib/game/levels.dart` contains the 20 campaign layouts and names.
- `lib/game/board.dart` paints the board, game objects and effects.
- `lib/screens/gameplay.dart` manages input, game routes and lifecycle.
- `lib/core/profile.dart` stores completed levels, best score and preferences locally.
- `lib/core/platform.dart` contains the editable publisher, version and support details.
- `assets/legal/` contains the in-app text. Run `python3 tools/legal_html.py` after edits to regenerate the standalone `legal/privacy.html` and `legal/terms.html`.
- `assets/icons/icon.png` is the original 1024 × 1024 listing icon. To regenerate launcher assets after changing the icon, run `dart run flutter_launcher_icons`. The wordmark, adaptive mark and audio can be regenerated with `python3 tools/branding.py` using Pillow and DejaVu Sans.
- `android/` contains the Gradle wrapper, app configuration and native audio and email integration.

The game pauses when the app loses foreground focus. To resume, choose Resume. The current attempt lives in memory and is discarded if Android kills the process. Restarting a level resets that attempt's score, layout and lives. The best score is the highest score from any single level.

## Release signing

1. Change `applicationId` in `android/app/build.gradle.kts` to a package ID you control before your first Play upload. Keep that ID for future updates.
2. Create and securely back up an upload key. Use an absolute path outside the project when creating the keystore.

```sh
keytool -genkeypair -v -keystore /absolute/path/to/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

3. Copy `android/key.properties.example` to `android/key.properties`. Enter the upload key's local absolute path and credentials. On Windows use forward slashes, such as `C:/Keys/upload-keystore.jks`. Keep the keystore and key properties private.
4. Build the signed APK and bundle.

```sh
flutter build apk --release
flutter build appbundle --release
```

Check `build/app/outputs/flutter-apk/app-release.apk` and `build/app/outputs/bundle/release/app-release.aab`. Release builds without local upload credentials are unsigned and cannot be published. The version name and version code come from the `version` field of `pubspec.yaml`.

## Google Play preparation

- Set the final package ID, publisher and valid support email. Open Contact Us on an Android phone and verify the prefilled draft in an installed mail app.
- Review the legal drafts with the publisher, update their effective date, and host the generated privacy document at **[PUBLIC_PRIVACY_POLICY_URL]**. Add the final public URL in Play Console.
- Prepare the store listing, screenshots, a Play-format listing icon and feature graphic. Complete content rating, target audience, ads and Data safety sections based on the actual signed release.
- Verify the current [target API requirement](https://developer.android.com/google/play/requirements/target-sdk) and follow [Android App Bundle signing guidance](https://docs.flutter.dev/deployment/android). The project targets Android API 36 or higher through Flutter's current toolchain.
- Test the signed build through Play internal testing. Check offline startup, touch, background/resume, sound/music, mail handling, resetting progress, and at least one complete campaign run. Check any Play testing requirement that applies to your developer account.

# Verification

Flutter stable 3.50.1, Dart 3.14.0, Android SDK 36, and Java 21 were used.

| Check | Result |
| --- | --- |
| `flutter doctor` | Flutter and the Android toolchain passed. Web and Linux desktop tools were unavailable. |
| `flutter pub get` | Passed. Locked dependency versions are in `pubspec.lock`. |
| `flutter analyze` | Passed with no issues. |
| `flutter test` | All 16 tests passed. |
| `flutter build apk --debug` | Blocked during dependency resolution. The Gradle Plugin Portal could not resolve the Kotlin DSL plugin 6.5.7 for this build environment. |
| Release APK and AAB | Publisher signing credentials are required for signed release outputs. |
| Physical Android device | Pending device verification. |

Automated coverage includes swept walls, paddle and brick corners, normal and strong hits, steel and prism behavior, scoring, attempts, completion, restart, pause/resume, progress and settings persistence, corrupted saves, startup, navigation, reset confirmation, and touch controls at 320×520, 800×920 and 720×420 logical pixels.

Run the following from the project root on a workstation with an Android toolchain:

```sh
flutter doctor
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter run
```

On a phone, test airplane-mode startup, all controls and result actions, music and effects independently, device background and resume, and the prefilled support email after configuring a real address. For signed release commands, see README.md.

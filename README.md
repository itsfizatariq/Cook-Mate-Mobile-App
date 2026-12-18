# CookMate

A mobile Flutter port of the original CookMate website. The original project
stays separate. The app includes its 11 screens, 12 sample recipes, food
photography, weekly planner, shopping checklist, accounts and local drafts.
People move between Home, Recipes, Planner and Account from the bottom
navigation bar. Saved recipes, sharing, the shopping list and Help sit inside
those tabs.

## Run on a phone

List attached phones and simulators, then run on one of them:

```sh
flutter pub get
flutter devices
flutter run -d <device-id>
```

To build without installing a debug app:

```sh
flutter build apk --debug
flutter build ios --simulator
```

The iOS project targets iOS 15 and later. A physical iPhone build needs signing
in Xcode. The Android debug APK lands in
`build/app/outputs/flutter-apk/app-debug.apk`. The iOS simulator bundle lands
in `build/ios/iphonesimulator/Runner.app`.

This project is mobile only. It has no web or desktop target and stores data
only on the phone or simulator where it is installed.

## Local data

Guest and account saves, plans, shopping checks and drafts stay separate.
Published recipes are visible to other profiles in the same install. Data stays
on the device through shared preferences. Reinstalling or clearing app data
removes it. Nothing syncs between devices.

Accounts are for the demo. Do not use a real password.

## Verification

```sh
flutter analyze
flutter test
dart run tool/check_source.dart
```

The last command needs Node.js and the original project next to this one. It
compares every recipe field and checks the food images byte for byte. Font
rendering and native controls vary by platform.

To rebuild launcher icons from `assets/images/cookmate-icon.svg`:

```sh
dart run tool/prepare_icons.dart
```

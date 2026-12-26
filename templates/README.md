# __APP_NAME__

Feature-first Flutter app: BLoC MVVM, Dio, GoRouter, English/Khmer, secure
token storage, and four environments.

## Run

Always pass the flavor, the entrypoint and the config file together; the app
refuses to start when they do not match.

```bash
# SIT
flutter run --flavor sit -t lib/main_sit.dart --dart-define-from-file=lib/core/configs/sit_config.json

# UAT
flutter run --flavor uat -t lib/main_uat.dart --dart-define-from-file=lib/core/configs/uat_config.json

# PreProd
flutter run --flavor preprod -t lib/main_preprod.dart --dart-define-from-file=lib/core/configs/preprod_config.json
```

With several devices connected, add `-d <device-id>` (list them with
`flutter devices`).

| Environment | Android flavor | iOS scheme | Entrypoint | Config |
|---|---|---|---|---|
| SIT | `sit` | `sit` | `lib/main_sit.dart` | `sit_config.json` |
| UAT | `uat` | `uat` | `lib/main_uat.dart` | `uat_config.json` |
| PreProd | `preprod` | `preprod` | `lib/main_preprod.dart` | `preprod_config.json` |
| Production | `production` | `prod` | `lib/main_prod.dart` | `prod_config.json` |

Only Android and iOS are configured for these environments.

## Build

Production is `production` on Android but `prod` on iOS.

### Android APK

```bash
# SIT
flutter build apk --release --flavor sit -t lib/main_sit.dart --dart-define-from-file=lib/core/configs/sit_config.json

# UAT
flutter build apk --release --flavor uat -t lib/main_uat.dart --dart-define-from-file=lib/core/configs/uat_config.json

# PreProd
flutter build apk --release --flavor preprod -t lib/main_preprod.dart --dart-define-from-file=lib/core/configs/preprod_config.json

# Production
flutter build apk --release --flavor production -t lib/main_prod.dart --dart-define-from-file=lib/core/configs/prod_config.json
```

Output: `build/app/outputs/flutter-apk/app-<flavor>-release.apk`. For a debug
APK, use `--debug` instead of `--release`.

### Android App Bundle (Google Play)

```bash
flutter build appbundle --release --flavor production -t lib/main_prod.dart --dart-define-from-file=lib/core/configs/prod_config.json
```

Output: `build/app/outputs/bundle/productionRelease/`. Release builds are signed
with the debug key for now, and Google Play rejects those. Set up release
signing in `android/app/build.gradle.kts` first.

### iOS

Needs macOS and Xcode. These builds are unsigned, so they only check that the
app compiles:

```bash
# SIT
flutter build ios --release --flavor sit -t lib/main_sit.dart --dart-define-from-file=lib/core/configs/sit_config.json --no-codesign

# UAT
flutter build ios --release --flavor uat -t lib/main_uat.dart --dart-define-from-file=lib/core/configs/uat_config.json --no-codesign

# PreProd
flutter build ios --release --flavor preprod -t lib/main_preprod.dart --dart-define-from-file=lib/core/configs/preprod_config.json --no-codesign

# Production
flutter build ios --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=lib/core/configs/prod_config.json --no-codesign
```

For TestFlight or the App Store, set your team under Signing & Capabilities in
Xcode, then build an IPA:

```bash
flutter build ipa --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=lib/core/configs/prod_config.json
```

Output: `build/ios/ipa/`.

## Startup flow

1. `lib/main_<flavor>.dart` calls `mainCommon()`, which checks the config and
   loads the saved language.
2. The splash screen shows while the saved session is restored. Every route,
   including deep links, waits on it. If startup fails or takes longer than
   10 seconds, it shows Retry.
3. The router then opens Home when a session is saved, or Login when not.

Login, logout and an expired session only save or clear the tokens. The
redirect in `lib/core/routes/config_router.dart` changes the screen, so do not
navigate after them yourself.

## Folder structure

```text
lib/
├── core/            # configs, network, routes, storage, theme, utils, widgets, FCM, crash reports
├── features/        # one folder per feature
│   ├── auth/        # model, repository, view, viewmodel
│   ├── home_screen/ # view, viewmodel
│   ├── notification/ # push token, pushes that arrive while the app is open
│   └── splash_screen/
├── localization/    # English and Khmer text; keep the same keys in both
├── shared/          # code reused by several features (pagination)
├── main.dart        # shared startup
└── main_<flavor>.dart
```

Features do not import each other. Screens are connected only in
`lib/core/routes/config_router.dart`.

`core/` does not import `shared/`, and `core/storage/` does not import
`core/network/`.

## Test

```bash
flutter analyze
flutter test
flutter test test/flavor_guard_test.dart test/network_test.dart --dart-define-from-file=test/test_config.json
```

The last command uses local servers on ports 8765 and 8766 only.

## Crash reports

Firebase Crashlytics is off (`crashlytics_enabled: false`) until Firebase is
registered for each environment. Once on, only release builds report. Errors
nobody caught are sent from
`lib/core/fcm_services/crash_reporting/crash_reporting_service.dart`. Never add tokens,
passwords or personal data to a report.

To turn it on for a flavor:

1. Set `crashlytics_enabled` to `true` in `lib/core/configs/<flavor>_config.json`.
2. Android: set `mappingFileUploadEnabled = true` for the flavor in
   `android/app/build.gradle.kts`.
3. iOS: set `CRASHLYTICS_ENABLED = YES` for the flavor.

A release build of an enabled flavor uploads its symbol files to Firebase, so
it needs internet. If you build with `--obfuscate`, upload the Dart symbols too
with `firebase crashlytics:symbols:upload`.

## Analytics

Google Analytics for Firebase is off (`analytics_enabled: false`) until Firebase
is registered for each environment. Once on, it counts opened screens, under the
route `name` in `lib/core/routes/config_router.dart`, and successful logins.
SIT also counts debug builds; the other flavors count release builds only. Add
events in `lib/core/fcm_services/analytics/analytics_service.dart`. Never send names, email
addresses, tokens or text the user typed.

To turn it on for a flavor, set `analytics_enabled` to `true` in
`lib/core/configs/<flavor>_config.json`, and on iOS `ANALYTICS_ENABLED = YES`.
Before you publish, declare the collection in the privacy policy and store forms.

## Performance

Firebase Performance Monitoring is off (`performance_enabled: false`) until
Firebase is registered for each environment. Once on, release builds report app
start and the response time of every call made with `AppService`. Queries are
left out and IDs become `id`.

To turn it on for a flavor, set `performance_enabled` to `true` in
`lib/core/configs/<flavor>_config.json`, and on iOS `PERFORMANCE_ENABLED = YES`.
For one row per endpoint, create custom URL patterns in Firebase console >
Performance > Network requests. They apply to new requests only.

## Placeholders to replace

- API hosts in `lib/core/configs/*_config.json`
- Login endpoint in `lib/core/network/api_endpoints.dart` and the response keys
  in `lib/features/auth/`
- Application and bundle IDs (`com.example...`) in `android/app/build.gradle.kts`
  and the Xcode project, plus Android release signing
- Starter Home content in `lib/features/home_screen/` and the splash icon in
  `lib/features/splash_screen/`
- Token refresh: assign `AppService.tokenRefreshAdapter` in `lib/main.dart`.
  Until then, a 401 signs the user out.
- Push notifications: off (`fcm_enabled: false`) until Firebase is registered
  for each environment. Connect
  `lib/features/notification/repository/notification_repository.dart` to the
  backend so the device token is stored; iOS also needs an APNs key in Firebase
- Notification icon: `android/app/src/main/res/drawable/ic_notification.xml`

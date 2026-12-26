# Flutter Project Structure — v1.10.0

This ZIP is the revised uploaded Agent Skill, not a standalone Flutter application. Start with SKILL.md. Original architecture guidance has been moved to references/architecture.md. Existing BLoC, Dio, GoRouter, auth, local/secure storage, localization, widgets and tests are retained.

New: four Dart entrypoints/config files, Android Gradle flavors (both DSLs), iOS xcconfig and plist merge templates, official FCM service, reference guides and a read-only structural check.

```bash
python3 scripts/validate_structure.py
python3 scripts/validate_structure.py --project /path/to/flutter-app
```

Copy/adapt only required templates, merge native configuration with existing project, use real app IDs and Firebase files, and resolve actual package versions. Package versions are chosen per project with scripts/plan_dependencies.py. Actual backend, notification payload and credential contracts are not supplied. See VALIDATION.md for executed checks and limitations.

## Generate and validate a full fixture on macOS

Install Flutter, Android SDK, JDK, Xcode and Ruby. From the extracted skill root:

```bash
flutter doctor -v
gem install xcodeproj --no-document
python3 scripts/create_validation_project.py ./validation_app --platform both
python3 scripts/create_validation_project.py ./validation_app --platform both --apply
python3 scripts/run_validation.py ./validation_app --mode all
```

The first command with the generator is a dry run; the second creates a previously nonexistent directory. On Linux select `--platform android` and run `--mode checks` and `--mode android` separately (copy reports before running the next mode), or use the CI matrix. A real Flutter application is generated on that machine using its installed SDK, rather than distributing stale generated platform wrappers. Fixture uses loopback URLs even for the production-named Android flavor (prod on iOS); Firebase packages compile but Firebase is disabled and no credentials or calls are made. Never run production app tests.

## GitHub Actions

Copy the extracted skill contents including the hidden `.github/workflows/flutter-validation.yml` directory into your own repository root. Review and commit it yourself if desired; no automatic push or workflow dispatch occurs. In Actions select **Flutter skill validation** and **Run workflow**. Pull requests touching skill code also trigger checks. Workflow has three independent jobs (analysis/tests on Linux, four Android debug builds plus production-named R8 release compilation on Linux, four unsigned iOS builds on macOS). Download each report artifact, including summary.json, per-command logs, and the resolved pubspec.lock. Set an exact Flutter version in the dispatch input to pin the SDK; empty uses stable. Record actual toolchain and lockfiles to reproduce a run. See references/validation-project.md for requirements and limitations.

## Android source sets and R8
Android now uses `production`, `preprod`, `uat`, and `sit`. The generator copies source-set manifests/resources and wires app/proguard-rules.pro into its fresh fixture release build type. Real application setup uses the templates/native/android/app tree plus actual Firebase files. iOS retains the existing prod scheme; the production Dart file remains main_prod.dart and configuration prod_config.json. The fixture tests compile the production-named release using loopback only, never launch it or use production Firebase.

```bash
flutter build apk --flavor production --release -t lib/main_prod.dart --dart-define-from-file=lib/core/configs/prod_config.json
```
Use only supplied/approved configuration, compile-only for real production. See references/android-flavors.md for merge and migration details.

## iOS Info and Firebase plist layout
The generator clones the Flutter SDK's generated Runner/Info.plist into Info-prod.plist, Info-preprod.plist, Info-uat.plist and Info-sit.plist and configures INFOPLIST_FILE for each Xcode scheme. The original Info.plist stays in place. Real projects place their four actual Firebase plist downloads in ios/Runner/Config with the exact names shown in references/ios-flavors.md. The skill contains only explicitly marked Firebase .example placeholders; never use them as credentials. Use copy-firebase-plist.sh in an FCM-enabled build phase to validate and select exactly one configuration. The generated compile-only fixture keeps FCM disabled and does not copy a Firebase registration file.


## Secure automatic token refresh (v1.4.0)

The Dio request wrapper now supports a backend-provided refresh adapter, single-flight concurrent access-token refresh, secure token-pair rotation, one safe GET replay, transient-error handling and logout/new-login protection. No new dependencies or dedicated DI directory are needed. The skill does not invent a backend refresh endpoint: configure `AppService.tokenRefreshAdapter` with the documented API implementation before enabling refresh. Without an adapter or refresh token, the original authenticated 401 sign-out behavior remains.

See [references/token-refresh.md](references/token-refresh.md) for the integration contract, storage migration, safety rules and test matrix. The isolated fixture includes fake refresh adapter and loopback retry regression tests.


## v1.5.0 splash and home screens

The starter now includes real features/splash_screen/ and
features/home_screen/ modules instead of the inline home placeholder.
GoRouter gates access until secure session restoration succeeds. Home provides
responsive layout, English/Khmer language selection and logout through the
existing Auth BLoC. See [references/startup-home.md](references/startup-home.md).

## v1.5.1 test and validation fixes

- Secure storage no longer keeps a permanent operation queue, which made
  widget tests hang.
- The login and expired-session network tests now run as one flow that starts
  the app once.
- The Python automation tests pass on macOS, where the temp folder is a symlink.
- `flutter analyze` is clean on the generated fixture. The deprecated FCM token
  calls are kept on purpose; see
  [references/fcm-configuration.md](references/fcm-configuration.md).

See [VALIDATION.md](VALIDATION.md) for what was run and what was not.

## v1.5.2 project README template

New projects now get a README.md from [templates/README.md](templates/README.md)
with run and build commands for every flavor. For example, to run SIT and build
a SIT APK:

```bash
flutter run --flavor sit -t lib/main_sit.dart --dart-define-from-file=lib/core/configs/sit_config.json
flutter build apk --release --flavor sit -t lib/main_sit.dart --dart-define-from-file=lib/core/configs/sit_config.json
```

Production is `--flavor production` on Android and `--flavor prod` on iOS; both
use `main_prod.dart` and `prod_config.json`.

## v1.6.0 storage folder and splash timeout

- Secure storage and preferences moved from `lib/shared/` to
  `lib/core/storage/`. `core/` no longer imports `shared/`, and storage no
  longer imports networking. Storage keys are unchanged.
- The splash shows Retry when startup takes longer than 10 seconds.

Existing projects keep working with the old folders; move them only if wanted.

## v1.7.0 push notifications while the app is open

- New `features/notification/`: asks for permission after sign-in, gets the push
  token, and removes it before logout. The backend call is a placeholder.
- New `LocalNotificationService`: shows pushes with `flutter_local_notifications`
  while the app is open, with a named Android category and its own icon.
- The full scaffold now needs Flutter 3.44+ (Dart 3.12+), Android SDK 37 and
  Android Gradle plugin 9.1.1+. Setup steps are in
  [references/fcm-configuration.md](references/fcm-configuration.md).

## v1.8.0 crash reports with Firebase Crashlytics

- New `CrashReportingService`: sends uncaught errors from release builds, with
  URLs and response content removed from network and data-format errors.
- Its own `crashlytics_enabled` setting per flavor, off by default and separate
  from push notifications.
- Android and iOS setup, including symbol upload, is in
  [references/crashlytics-configuration.md](references/crashlytics-configuration.md).

## v1.9.0 package versions chosen by the project

- No fixed package versions any more. `flutter pub add` chooses the newest
  release that fits the project's Flutter version and writes the real number.
- New read-only `scripts/plan_dependencies.py` prints that command for the
  packages a project is missing. Packages it already has are kept.
- `scripts/tested_versions.json` holds the tested range. The script warns about
  versions outside it, and `--tested` gives a fallback command.

```bash
python3 scripts/plan_dependencies.py --project /path/to/flutter-app
```

## v1.10.0 Analytics and Performance Monitoring

- New `AnalyticsService`: reports opened screens under their route name, and
  logins. Advertising permissions and ad personalization are off.
- New `PerformanceService`: reports the response time of every API call from
  release builds, without IDs or search text.
- Each has its own setting per flavor, `analytics_enabled` and
  `performance_enabled`, off by default.
- The Firebase services are now together in `lib/core/fcm_services/`:
  `fcm_config/`, `analytics/`, `crash_reporting/` and `performance/`. Existing
  projects keep working with the old folders; move them only if wanted.
- Setup is in
  [references/analytics-configuration.md](references/analytics-configuration.md)
  and [references/performance-configuration.md](references/performance-configuration.md).

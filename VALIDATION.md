# Review and validation — revised skill v1.0

## Original review
- FCM: absent; the original skill mentioned Firebase as an optional service only.
- Android flavors: absent; original guidance covered Android SDK and secure-storage backup only, not Gradle product flavors.
- iOS flavors: absent; original guidance covered deployment target only, not Xcode schemes/configuration mapping.
- Dart environment configuration: partial (SIT, UAT, production); PreProd and flavor-specific entrypoints were missing.

## Executed
- Confirmed all 61 substantive original files retained, with targeted updates to SKILL.md, environment/config reader, existing config JSONs, main.dart and dependency snippet. Removed macOS archive metadata only.
- Exact requested SKILL.md section and YAML field order validated; YAML, JSON, plist, XML, Python syntax, and relative Dart imports checked.
- Structural validation passed for four config mappings/entrypoints, both Android Gradle snippet variants, four iOS xcconfig files, FCM service presence and reference links.
- Negative check confirmed a mismatched PreProd JSON key fails validation.
- iOS plist copy shell syntax passed.
- ZIP archive integrity checked.

## Not executed / limitations
- No Flutter or Dart executable: Flutter pub get, analyzer, format, Dart regression tests and Android/iOS builds were not executed.
- Native templates must be merged in a real Flutter project. iOS schemes/configurations and Gradle plugin settings are documented, not generated into an actual project. Actual app identifiers, icons, signing and Firebase files are not supplied.
- Firebase disabled by default; permissions, initial tokens, real notification routing, backend token association, and background data work require project-specific integration and a verified non-prod device/project.
- Package compatibility and native setup require target SDK validation. Existing auth templates contain illustrative API paths/response keys and did not implement automatic token refresh at that release (superseded by v1.4 below).
- New metadata version 1.0 and author vannet follow the user's template and previously supplied name. Original archive not overwritten.
- No production services or Firebase notification sends were accessed.

## v1.1.0 validation automation update

Executed here:
- Prior skill archive extracted with ZIP integrity checked; existing architecture, Dart templates and native configuration snippets preserved.
- Four Python regression tests passed: dry run and refusal to overwrite, generated overlay and both Android DSL merges (synthetic fixture Gradle/manifest), refusal of unsafe/foreign configuration, accurate blocked status with mocked unavailable tools.
- Existing structural checks passed. CI workflow YAML and package manifest parsed. Actual generator invocation with --apply correctly failed because Flutter SDK was missing, without creating a fixture.
- Flutter, Dart, Ruby and Xcode executables are not available locally. No true generated Flutter project, Dart analysis/test run, native build, Ruby/Xcode project mutation or GitHub Actions job executed here. Python tests do not validate Xcodeproj APIs, Gradle build semantics, package resolution or Flutter code.
- CI workflow is delivered but not committed, pushed or triggered. Stable SDK default and dependency constraints need validation on target SDK; use exact version and resolved lockfile where required.
- Firebase stays disabled in all four fixture environments; production-named builds use loopback, no service credentials. Live FCM, signing, real backend and deployment remain outside fixture scope. At v1.1 the original token-refresh limitation remained (superseded by v1.4 below).

## v1.2.0 Android source-set and R8 update

Previous v1.1.0 used Android prod rather than production, and had Gradle snippets but no individual Android source-set manifests/resources or proguard-rules.pro. Added all four actual source-set templates (production, preprod, uat, sit), app labels and FCM placeholder documentation, targeted ProGuard rules and Gradle release snippets. Android fixture generator copies these, updates release config, and runner maps prod Dart entrypoint to production native name, adds a production-named R8 release compile. iOS prod unchanged, shared topic prefix unchanged.

Executed: structural checks of four Android source sets, XML, placeholders, Gradle/R8 snippets; Python regression tests for both DSL merges, source-set generation, blocked SDK status and mocked native build command mapping. Mocked subprocess tests are not Flutter builds.

Not executed: actual Android Gradle/R8 build, Flutter analyze/Dart tests, iOS builds, GitHub Actions execution, real Firebase config/device tests. Four real google-services.json files and icons are not supplied; .example files deliberately cannot initialize Firebase. No production runtime tests. Existing projects need a scoped rename/merge and release validation; generator only applies to a fresh fixture.

## v1.3.0 iOS plist layout update
Previous version had four iOS xcconfig files and a Firebase copy script that used Runner/Firebase/<flavor>/GoogleService-Info.plist. It did not have the requested individual app Info plists or exact-case Runner/Config filenames. Added templates/native/ios/Runner/Info-prod.plist, Info-preprod.plist, Info-uat.plist, Info-sit.plist and four explicitly inert .plist.example files in Runner/Config (PROD, PreProd, UAT, SIT). Updated xcconfig mappings, fixture generator, Xcode configuration script, FCM copy script and references. The generator clones the SDK's actual Info.plist and preserves the original. Updated copy script checks selected relative path, bundle/project/app identity, then uses canonical GoogleService-Info.plist in the built bundle.

Executed: seven Python regression tests passed, including original plist preservation, four generated plist variants and placeholders, refusal to overwrite, all four mismatched/missing Firebase file selection failures. Structural validation checked all Android/iOS mappings and plist XML. Shell syntax of copy script passed. ZIP integrity checked.
Not executed: Ruby/Xcode project configuration, actual Info.plist processing, successful Firebase copy with real registration (PlistBuddy and actual credentials unavailable), Flutter analyze/tests, Android/iOS builds, GitHub Actions or runtime notifications. The four Firebase .plist.example files are not actual registrations and must not be renamed as if real. Existing customer apps should clone and preserve their actual Info.plist. Compile fixture has no Firebase copy phase and remains disabled. No access to production environments.


## v1.4.0 secure automatic token refresh

Added the contract-neutral refresh adapter, single-flight service, conditional token-pair rotation in secure storage, legacy key migration, session generation invalidation, transient cooldown, one bodyless GET replay, expiration BLoC state reset, and regression test templates. Existing Android/iOS/FCM configurations and CI workflow remain. Removed unused independent token setters in the reusable storage template so credentials cannot be rotated through separate writes; migrate callers to saveTokens/rotateIfCurrent. No backend contract was invented. The adapter is intentionally unconfigured until the real backend contract is supplied.

Executed here: structural validator (including refresh files) passed; seven Python automation tests passed, including mock native command mapping and blocked-tool handling. ZIP archive integrity and file/reference inventory checked. Python tests do not run any Dart code.

Not executed: Flutter dependency resolution, dart format, Flutter analyze, new or existing Dart unit/widget/loopback tests, actual Android/iOS builds, GitHub Actions, and device secure-storage/Firebase/backend integration. Flutter/Dart/Xcode unavailable in this environment. Native signing, actual Firebase files, endpoint/payload contract, production HTTPS and refresh eligibility require application-specific configuration. No production services tested or accessed. Secure-storage persistence and failure paths require real device QA; no guarantee of deletion on an inaccessible platform store.


## v1.5.0 Splash and Home feature modules

Added four ViewModel/state files and two responsive screens under
features/splash_screen and features/home_screen, a startup/Home integration
reference and regression suite. Replaced the Home route placeholder; the
splash Cubit gates navigation until local secure-storage initialization,
with retry and lifecycle management. Home provides persisted English/Khmer
language choice and existing auth logout. Firebase configuration verification
still happens before mounting the Flutter app; listeners start after session
restoration. No additional packages, backend assumptions or native launch
screen changes.

Executed in this environment:
- Structural validation: 80 PASS checks, including feature files, route wiring,
  regression suite, and prior flavor/FCM mapping.
- Seven Python automation tests passed; these mock tooling and do not compile Dart.
- 169 relative Dart imports/parts and test package references target existing files;
  localization maps have 38 matching keys.
- 51 previous native, FCM, authentication, networking, secure storage, token
  regression and dependency files checked byte-for-byte unchanged.
- ZIP integrity and previous file retention verified.

Not executed: Flutter pub get, dart format, flutter analyze, Flutter/Dart
unit/widget/loopback regression suites, Android/iOS builds or native/device
tests. Flutter, Dart and Xcode are not installed. The new screen templates
are not compile- or device-verified. Existing backend/Firebase registration
requirements remain. No production services or test notifications accessed.


## v1.5.1 fixes from the first real Flutter run

Run on macOS with Flutter 3.47.5 (Dart 3.13.4) and Xcode 27.2, on a freshly
generated fixture.

Fixed:
- SecureStorageService kept one permanent operation chain, which deadlocked
  widget tests across fake-async zones. The chain is now dropped when idle.
- network_test.dart started the real app on the real clock and then pumped the
  splash animation on the fake one. The login and 401 checks now run in one
  test, on the test clock, with a single main().
- test_validation_automation.py failed on macOS because its temp folder is
  reached through a symlink, which the generator refuses.
- Analyzer hints, which make `flutter analyze` exit nonzero. getToken and
  onTokenRefresh keep scoped ignores; see references/fcm-configuration.md.

Not executed: GitHub Actions, device or simulator runs, signing, live Firebase
and backend integration.


## v1.5.2 project README template

Added templates/README.md with per-flavor run and build commands, linked from
SKILL.md. The structure validator checks that the template covers every flavor.
Built in a real project with these settings: production app bundle and unsigned
iOS prod release. Not executed: the IPA command, which needs Apple signing, and
`flutter run` on a device.


## v1.6.0 storage folder and splash timeout

Moved the storage services to lib/core/storage and split TokenPair and
SessionSnapshot out of the token refresh model, so core does not import shared
and storage does not import networking. Added a 10 second startup limit to
SplashViewModelCubit with a regression test. The structure validator checks both
import rules on the templates only, so existing projects are not failed.

Run on macOS with Flutter 3.47.5: structure validator, seven Python tests, and
run_validation.py --mode checks on a fresh fixture (analysis and all Dart tests)
passed. Not executed for this version: Android/iOS builds of the fixture, GitHub
Actions, and device runs.


## v1.7.0 notifications while the app is open

Added features/notification, LocalNotificationService (flutter_local_notifications
23.2.0), its Android icon and channel entries, and the matching native setup in
the fixture generator. The structure validator checks the setup.

Run on macOS with Flutter 3.47.5 and Xcode 27.2 on a fresh fixture: analysis, all
Dart tests, debug builds of all four flavors on Android and iOS (unsigned), and
the Android production R8 release. Nine Python tests passed. In a real project
with these files, a notification shown while the app was open appeared on an
Android emulator (high importance) and an iOS simulator, and was cleared again.

Not executed: a Firebase push delivered to an open app with this version, taps on
a device, APNs delivery, signing, and GitHub Actions.


## v1.8.0 crash reports with Firebase Crashlytics

Added CrashReportingService, FirebaseSetup (shared with FCM), the
crashlytics_enabled setting, the iOS symbol upload script and the matching
native entries. The fixture keeps Crashlytics off. The structure validator
checks the setup, and does not fail existing projects without Crashlytics.

Run on macOS with Flutter 3.47.5 and Xcode 27.2 on fresh fixtures: analysis, all
Dart tests, debug builds of all four flavors on Android and iOS (unsigned), and
the Android production R8 release. Eleven Python tests passed. In a real project
with these files and Firebase registered, release builds showed reporting on for
SIT and off for UAT on an Android emulator, and one test crash each from an
emulator and a phone appeared in the Firebase console.

Not executed: a crash report from an iOS device, readable native iOS crashes in
the console, CocoaPods builds, the Groovy snippet, signing, and GitHub Actions.


## v1.9.0 package versions chosen by the project

Removed the fixed package versions. Added scripts/plan_dependencies.py,
scripts/tested_versions.json and structure checks for both.

Run on macOS with Flutter 3.47.5: structure validator and 13 Python tests passed.
On a fresh fixture with the newest versions pub chose, including go_router 18 and
cached_network_image 4, analysis and all Dart tests passed, as did debug builds
of all four flavors on Android and iOS (unsigned, Xcode 27.2) and the Android
production R8 release. In an existing project the script kept every package and
changed nothing.

Not executed: running these builds on a device, an older Flutter SDK, FVM
projects, signing, and GitHub Actions.


## v1.10.0 Analytics and Performance Monitoring

Added AnalyticsService, PerformanceService, EndpointHelper, the analytics_enabled
and performance_enabled settings and the matching native entries. The fixture
keeps both off. The structure validator checks the setup, and does not fail
existing projects without them.

Run on macOS with Flutter 3.47.5 and Xcode 27.2 on fresh fixtures: analysis, all
Dart tests, debug builds of all four flavors on Android and iOS (unsigned), and
the Android production R8 release, which contained no advertising permissions.
Fourteen Python tests passed. In a real project with the same setup and Firebase
registered, SIT release builds on an Android phone sent screens and events seen
in DebugView, and measured login, token refresh and other API calls. A UAT
release build of that project sent nothing.

Not executed: either service on an iOS device, a project with only one of them,
the Xcode copy phase with only Analytics or Performance on, the Groovy snippets,
signing, and GitHub Actions.

The four Firebase folders were then moved to lib/core/fcm_services/. After the
move, on a fresh fixture: analysis, all Dart tests, the iOS SIT debug build and
the Android production R8 release passed, and so did fifteen Python tests. The
other flavors were built before the move only.

# Verification

Read-only deterministic check: python3 scripts/validate_structure.py (skill) or python3 scripts/validate_structure.py --project PATH (target app). The script reports incomplete native configuration and placeholder registrations; it does not build or connect externally.

On target app with Flutter installed:
- Review pubspec and dependency constraints; resolve official Firebase versions against actual SDK.
- Inspect every test and external probe. For inherited tests use local fixtures only; test/test_config.json is loopback and network fixtures override public endpoints. Check before running; no production service access.
- Run flutter pub get, dart format lib test, flutter analyze, flutter test. Run network fixture tests separately with flutter test test/network_test.dart --dart-define-from-file=test/test_config.json when safe.
- For each flavor, verify correct JSON key, entrypoint, native label and identifier, scheme or Gradle flavor, expected Firebase project and app ID, and isolated token/topic registration.
- Negative tests: mismatched native flavor or Dart entrypoint, invalid env_key, missing FCM opt-in registration, topic validation, unauthorized route, listener disposal. Device tests require explicit non-prod Firebase access and actual native files.
- Build Android and iOS for each supplied configuration; production compile-only; skip and explain iOS if macOS/Xcode unavailable. Never send production test notifications. Report actual commands, passed/failed/skipped checks and unresolved requirements.

Android: verify all four source sets, manifests, strings, real Firebase file identity when FCM is enabled, and the R8 release rules. The fixture performs an additional production-named release compile; require scoped non-prod release runtime QA before using shrink settings for a real app.

For iOS, validate all four Info plist files and matching Xcode INFOPLIST_FILE values, exact-case Runner/Config Firebase filename mapping, identity checks and only one canonical GoogleService-Info.plist in the built bundle when FCM is enabled. Exercise mismatched selection and missing/incorrect identifiers without contacting Firebase.


Crash reports: run flutter test test/crash_reporting_test.dart. Verify that one enabled flavor reports and a disabled one does not, as described in crashlytics-configuration.md.

Analytics and Performance: run flutter test test/analytics_test.dart test/performance_test.dart. Verify screen names without IDs, endpoint names without IDs or queries, and that a failing measurement does not break a request. On a device, check one enabled and one disabled flavor as described in analytics-configuration.md and performance-configuration.md.

Token refresh: run `flutter test test/token_refresh_test.dart test/secure_storage_test.dart` and the separate loopback network suite. Expect single-flight rotation, late-401 reuse, missing-adapter fallback, transient cooldown, logout/login race protection, authenticated GET retry once, no write replay, no refresh on anonymous 401 and storage migration. Actual backend tests require supplied contracts and authorized non-production environments.

Startup and Home: run flutter test test/startup_home_test.dart test/app_test.dart. Verify guarded startup, retry, session restoration, safe local language selection, compact/wide layouts, logout and Cubit disposal.

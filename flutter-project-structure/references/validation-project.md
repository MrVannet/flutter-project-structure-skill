# End-to-end validation fixture and CI

## Goal
Validate the actual shipped Dart and native templates, rather than a separate demo implementation. The generator uses the local Flutter CLI to create platform wrapper files, copies the original skill templates and tests, replaces the template test package imports with skill_validation, and uses a dedicated fixture manifest. It deliberately retains inherited illustrative auth/API code and tests; it does not invent new service contracts.

## Local workflow

Requirements:
- Python 3.10+, Flutter and Dart, compatible SDK/package versions.
- Android build: Android SDK and compatible Java/Gradle.
- iOS build: macOS, Xcode, Ruby and xcodeproj gem; CocoaPods if required by Flutter/plugin stack.
- Network access for dependencies/toolchain setup; no production or external service requests from tests.

From skill root:
```bash
python3 scripts/create_validation_project.py ./validation_app --platform both
python3 scripts/create_validation_project.py ./validation_app --platform both --apply
python3 scripts/run_validation.py ./validation_app --mode all
```

On Linux use `--platform android` and `--mode android` for native builds, `--mode checks` for analysis/tests; each mode writes its own current summary (archive the previous summary before rerunning). Run both with a fresh generated project. The runner never deploys or launches apps. It only operates on the marked fixture and verifies loopback config and that FCM and Crashlytics are disabled. Inspect the packaged tests before executing; do not add network tests against live services.

## Implementation details
- Four Android Gradle product flavors (sit, uat, preprod, production) are merged into newly generated Kotlin/Groovy build files using snippets; source-set manifests, strings and proguard-rules.pro are copied. Labels and identifiers use fictional com.example.skillvalidation IDs; non-prod suffixes are illustrative. Android minSdk is at least 24; backup disabled for secure storage.
- macOS generator clones generated project/target build configurations and shared Runner schemes using Ruby xcodeproj plus scheme XML. It preserves Flutter base configuration references, sets fixture bundle IDs, labels, separate Info-<flavor>.plist paths, matching Runner/Config Firebase file paths, iOS minimum 15, and maps existing CocoaPods configs if present. Uses the SDK's generated SPM/CocoaPods setup; if Flutter generates a Podfile later or changes its template, inspect configuration mappings and adjust manually. The generator clones the SDK Info.plist without overwriting its original, adds only inert Firebase .example placeholders, and omits the Firebase copy phase. No real credentials or native Firebase files are synthesized. Original native FCM merge templates remain available for actual apps.
- Build configs for all four flavor names point at loopback. Firebase dependency code is compiled, but Firebase initialization is disabled. Actual Firebase permission, APNs, registration, foreground/background/terminated notification behavior require separate approved device testing.
- Analysis/test sequence: flutter pub get; dart format (fixture only); flutter analyze; inherited local unit/widget tests without defines; additional flavor-guard tests and local HTTP fixture tests using test/test_config.json. Network tests use loopback fixture servers. Port 8765 and 8766 must be free. The separate local test invocation avoids invalidating the inherited test that expects no defines.
- Android and iOS compile debug artifacts using all four explicit flavor targets and JSON files. The iOS commands are unsigned and prove no signing/deployment capability. The fixture also compiles a production-named R8 release APK (not launched or deployed). Production name does not mean production credentials or endpoint access.
- Each command writes its exit code and status to validation-results/summary.json and captures stdout/stderr in logs. Missing tools or prior dependency errors mark affected commands blocked. Failure returns nonzero. Doctor is diagnostic; unrelated tool warnings do not fail requested checks.
- If a Flutter/Dart test or build fails, report exact logs; fix scoped template problems, regenerate and rerun. Do not suppress analyzer/test failures or claim success from structural checks.

## GitHub Actions workflow

The included .github/workflows/flutter-validation.yml runs on workflow_dispatch and code-changing pull requests. It uses read-only repository permissions and Linux/macOS hosted runners, with a third-party Flutter setup action and standard checkout, Python/Java/Ruby setup and artifact upload actions. Review action versions and pin to approved commit SHAs if your organization requires supply-chain pinning. You can dispatch with an exact Flutter version; default stable is floating. Workflow and scripts record actual Flutter version and resolved pubspec.lock. No deployment, signing or production secrets are requested.

Jobs:
- analyze-and-test (Ubuntu): package structural verification, Python automation regressions, actual Flutter analyze, local unit/widget tests, flavor guard and local network fixture tests.
- android-four-flavors (Ubuntu): compile debug APKs for sit, uat, preprod, production and a production-named R8 release APK.
- ios-four-flavors (macOS): configure generated Xcode project, compile unsigned iOS builds for sit, uat, preprod, prod.

View logs and artifact summaries in Actions; unavailable or failed setup is a job failure. Actions may require enabled hosted runners and billing allowance. Do not push, dispatch or modify the user's repository without permission. The delivered workflow has not yet run in GitHub Actions.

References:
- https://docs.flutter.dev/deployment/flavors
- https://docs.flutter.dev/deployment/flavors-ios
- https://docs.flutter.dev/testing/overview
- https://docs.github.com/actions/using-jobs/using-a-matrix-for-your-jobs
- https://github.com/CocoaPods/Xcodeproj

---
name: flutter-project-structure
description: Create, configure, generate, migrate, review, or validate feature-first Flutter MVVM projects with splash_screen, home_screen and authentication using BLoC, Dio, GoRouter, English/Khmer localization, secure storage, Dart config files, native Android Gradle flavors, iOS Xcode schemes, Firebase Cloud Messaging (FCM), Firebase Crashlytics, Google Analytics for Firebase, Firebase Performance Monitoring, and SIT/UAT/PreProd/Prod. Trigger for Flutter scaffolding, lib folder organization, feature modules, environment setup, push notifications, crash reporting, analytics events, screen tracking, API response times, product flavors, bundle identifiers, secure token rotation, single-flight refresh, expired sessions, and architecture review.
license: MIT
metadata: {author: vannet, version: "1.10.0"}
---

# Flutter Project Structure

## When to Use

- Initialize or review a Flutter project, create a feature, add core infrastructure, or migrate existing code.
- Configure native Android/iOS flavors, environment JSON, separate Dart entrypoints, Firebase/FCM, notification topics, Crashlytics crash reports, Analytics or Performance Monitoring.
- Work with BLoC MVVM, Dio networking, automatic access-token refresh, secure storage, GoRouter, English/Khmer localization or reusable UI. Generate splash_screen and home_screen feature modules and route startup, login and home.
- Validate project structure, dependencies, environment mapping, notification lifecycle or native build settings.
- Create an isolated validation fixture and execute Flutter analysis, unit/widget/loopback tests, or compile all four Android/iOS flavors locally or in GitHub Actions.

## Workflow

**First, unpack the templates.** In this edition `templates/` is packed in `templates.zip` to fit the catalog's file limit. If `templates/` is missing, run this in the skill's own folder before following any step or link that uses it:

```bash
python3 -m zipfile -e templates.zip .
```

The same files can be read at https://github.com/MrVannet/flutter-project-structure-skill/tree/main/templates.

1. Inspect AGENTS.md, pubspec.yaml, SDK, lib/, Android/iOS files, existing conventions, tests and working-tree state. Select scaffold, targeted configuration, feature generation, migration, read-only audit or validation. Use `python3 scripts/validate_structure.py --project TARGET` for a read-only baseline.
2. Follow [references/architecture.md](references/architecture.md) for the original feature-first folder tree, BLoC events/state, repositories, networking, routes, localization, storage, widgets, templates and tests. Preserve working conventions; copy only required templates and their dependencies. Choose package versions with `python3 scripts/plan_dependencies.py --project TARGET` (read-only): keep what the project has, and add missing packages with the printed `flutter pub add` command, which has no fixed numbers so Flutter chooses the newest compatible versions. Never write version numbers from memory. Settle every `CHECK` line first. See "Package versions" in that reference.
3. Configure four environments using [references/flavor-configuration.md](references/flavor-configuration.md): SIT, UAT, PreProd and Prod, with one native flavor, Dart entrypoint and non-secret JSON file per environment. Retain the existing production enum/key for compatibility; map it to Android production and retain iOS prod. Validate alignment at startup.
4. Configure Android Gradle using [references/android-flavors.md](references/android-flavors.md). Merge Kotlin or Groovy product flavor snippets. Create android/app/src/{production,preprod,uat,sit}/AndroidManifest.xml and res/values/strings.xml; merge supplied icons and real per-flavor Firebase JSON. Add app/proguard-rules.pro and configure the existing release build type, preserving signing and optimization policy. Never fabricate Firebase files.
5. Configure iOS using [references/ios-flavors.md](references/ios-flavors.md). Use shared lowercase schemes, matching Debug/Profile/Release configurations, actual bundle IDs, display names, icons, separate Info-{prod,preprod,uat,sit}.plist files, and exact-case Firebase plist selection from Runner/Config. Preserve existing signing/capabilities and build dependency manager.
6. Configure FCM with official firebase_core and firebase_messaging packages as described in [references/fcm-configuration.md](references/fcm-configuration.md). Validate Firebase project/app identity, initialize once, manage permissions, tokens, token refresh, topics, foreground/background/terminated events and validated navigation. Do not enable messaging until supplied registration is verified. Do not invent server payload or registration contracts. Copy `features/notification/` (asks for permission after sign-in, gets and saves the token) and `LocalNotificationService`, which shows pushes with flutter_local_notifications while the app is open, together with its native setup. For crash reports, follow [references/crashlytics-configuration.md](references/crashlytics-configuration.md): `CrashReportingService` has its own `crashlytics_enabled` setting, stays off in every other flavor and reports only from release builds. For screens and events, follow [references/analytics-configuration.md](references/analytics-configuration.md) (`analytics_enabled`, `AnalyticsService`); for app start and API response times, follow [references/performance-configuration.md](references/performance-configuration.md) (`performance_enabled`, `PerformanceService`). Add only the services the user asked for, each in the flavors they chose.
7. Compose startup and landing screens using [references/startup-home.md](references/startup-home.md): create splash_screen, home_screen and auth for new projects, reuse existing screen modules for migrations, and gate GoRouter until secure storage restore completes. Include localized loading, retry, responsive Home and logout without inventing backend data.
8. Configure authenticated networking using [references/token-refresh.md](references/token-refresh.md). Reuse the secure token pair store, single-flight refresh service, conditional rotation and single bodyless GET replay. Inspect the backend contract and register its refresh adapter at startup; leave it unset when details are missing.
9. For changes, review dependencies and imports; inspect and adapt matching templates. Run `python3 scripts/validate_structure.py` for skill/template structural checks, and `python3 scripts/validate_structure.py --project TARGET` for project mapping evidence. Inspect tests, then run Flutter dependency resolution, formatting, analysis and local/mock tests when tooling is available. Use explicit non-production flavor for runtime builds/tests, production compile-only if authorized. Read [references/testing.md](references/testing.md) for the validation matrix.

10. For a new project, or when asked to document flavors, write the project's README.md from [templates/README.md](templates/README.md): run commands for SIT, UAT and PreProd, build commands for all four flavors (APK, app bundle, iOS, IPA), startup flow, folder structure, tests and remaining placeholders. Replace `__APP_NAME__`, drop sections for platforms or features the project lacks, and keep every command in step with the actual flavors, entrypoints and config files. Replace the README that `flutter create` generates; merge into any other existing README. Do not add a production run command.

11. For end-to-end validation, read [references/validation-project.md](references/validation-project.md). Generate a fresh fixture with `python3 scripts/create_validation_project.py TARGET --platform both --apply` on macOS (Android only on Linux). Execute `python3 scripts/run_validation.py TARGET --mode all`. Use the included GitHub Actions workflow for separate analysis/test, Android and macOS iOS jobs. Inspect and preserve JSON/log evidence; never report success for blocked checks.

## Output Format

- New project: feature-first lib/ layout, starter splash_screen, home_screen and auth modules, only required additional files, compatible dependencies, applicable tests and a README.md with per-flavor run and build commands; for flavor/FCM setup include environment files, Dart entrypoints, platform changes and documented manual registrations.
- Targeted request: minimal proposed or applied changes to the relevant files; preserve unrelated behavior.
- Validation fixture: generated app containing original templates, four isolated non-secret build configurations, platform-specific native flavors, local tests, command logs and JSON summary. Firebase disabled; no real service access.
- Audit: findings by component (present, partial, missing), file evidence and priorities; no file edits.
- Final report: list created/modified files, dependencies, environment mapping, manual configuration and checks with passed/failed/skipped status. Include run commands and explicit placeholders. Do not claim runtime or build checks passed unless executed.

## Guardrails

- Never overwrite existing files, signing settings, or user edits blindly. No destructive edits, Git commits/pushes, publication, or deployment without authorization. Audit is read-only.
- Preserve existing BLoC MVVM, feature ownership, import direction, English/Khmer localization, auth, routing and storage conventions. Do not introduce a dedicated dependency injection layer or service locator.
- No custom flavor/FCM packages; use native Flutter/Dart and official Firebase packages, plus flutter_local_notifications for pushes that arrive while the app is open. Add only justified dependencies. Never change the version of a package the project already uses without asking.
- No secret values in JSON, source or logs; do not log device tokens, payloads, credentials or private request content, and keep them out of crash reports, analytics events, screen names and measured URLs.
- Never guess backend contracts, registered app IDs, Firebase options or signing details; existing example auth endpoints are illustrative only.
- Fail closed on flavor/Firebase mismatch; disable FCM, Crashlytics, Analytics and Performance Monitoring until supplied registration is verified. Do not silently fall back to production.
- No production runtime tests, API probes, notification sends, topic tests or test crashes. A test crash in a non-production flavor needs approval too, because it creates a real issue in Firebase. Inspect inherited tests for external access first.
- Never invent a refresh endpoint, payload or success/rejection schema. Use a separate bounded client, suppress credential logging, do not retry ambiguous refresh failures, and prevent stale refresh results restoring a logged-out session. Replay only safe bodyless GET once by default. Never claim backend integration works until tested.
- Validation generator operates only on a new destination; runner refuses unmarked projects and non-loopback config. Do not launch or deploy fixture apps. Native fixture setup may differ from customer project signing or plugin requirements.
- Report missing inputs, skipped checks and limitations. Run local deterministic checks before making claims about support.

# Dart environment and native flavor mapping

| Dart enum | JSON env_key | Android CLI flavor | iOS CLI flavor | Entrypoint | JSON |
|---|---|---|---|---|---|
| sit | sit | sit | sit | lib/main_sit.dart | lib/core/configs/sit_config.json |
| uat | uat | uat | uat | lib/main_uat.dart | lib/core/configs/uat_config.json |
| preprod | preprod | preprod | preprod | lib/main_preprod.dart | lib/core/configs/preprod_config.json |
| production | production (prod alias accepted) | production | prod | lib/main_prod.dart | lib/core/configs/prod_config.json |

ConfigReader uses build defines for original host, root_api and env_key fields, plus fcm_enabled, crashlytics_enabled, analytics_enabled, performance_enabled, firebase_project_id, firebase_android_app_id and firebase_ios_app_id. The Firebase values are public registration identifiers, not service account credentials. Fill actual values; all four Firebase services are off by default, and sample hosts are illustrative only. It validates explicit Dart entrypoint, native appFlavor and selected config before startup. The legacy main.dart entrypoint remains usable for local tests without a native flavor; never use it for production fallback.

Use this command after merging the native flavor changes:

```bash
flutter run --flavor sit -t lib/main_sit.dart --dart-define-from-file=lib/core/configs/sit_config.json
flutter run --flavor uat -t lib/main_uat.dart --dart-define-from-file=lib/core/configs/uat_config.json
flutter run --flavor preprod -t lib/main_preprod.dart --dart-define-from-file=lib/core/configs/preprod_config.json
flutter build apk --flavor production -t lib/main_prod.dart --dart-define-from-file=lib/core/configs/prod_config.json
```

[templates/README.md](../templates/README.md) has the full per-flavor run and build commands for a project's README, including app bundle, iOS and IPA.

Production command is compile-only, not a runtime test. Do not register config JSON as assets. Preserve existing app identifiers; the suffix pattern in native snippets is suggested, not asserted. Configure IDE run settings and CI to pass all three parameters. Use local test_config.json for fixture tests: do not run tests against source production defines.

Android now uses production exactly; iOS retains prod. All platforms keep main_prod.dart and prod_config.json. On an existing Android project migrate old prod source sets and CLI aliases only after checking imports, IDE/CI tasks, signing and Firebase mappings; never retain both production and prod product flavors by accident. The shared FCM topic prefix remains prod for compatibility.

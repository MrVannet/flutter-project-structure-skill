# Architecture and original conventions

This reference preserves the uploaded skill’s detailed conventions. For flavor, FCM, native setup and safety, the current SKILL.md and dedicated configuration references take precedence. Inspect inherited tests before execution; local fixtures only, no production access. Example endpoints and response mappings in the original auth templates are placeholders, not an approved backend contract.

## Purpose

Create and maintain a clean, feature-first Flutter project structure based on the layout below. Keep shared application infrastructure under `core/`, feature-specific code under `features/`, and app-wide resources in their dedicated top-level folders.

## Target structure

```text
assets/
├── app_logo/
├── icons/
├── images/
└── svgs/

lib/
├── core/
│   ├── configs/
│   │   ├── config_reader.dart
│   │   ├── environment.dart
│   │   ├── firebase_setup.dart       # only when a Firebase service is selected
│   │   ├── preprod_config.json
│   │   ├── prod_config.json
│   │   ├── sit_config.json
│   │   └── uat_config.json
│   ├── fcm_services/                 # Firebase services; only the selected ones
│   │   ├── fcm_config/
│   │   │   ├── fcm_service.dart
│   │   │   └── local_notification_service.dart
│   │   ├── analytics/
│   │   │   └── analytics_service.dart
│   │   ├── crash_reporting/
│   │   │   └── crash_reporting_service.dart
│   │   └── performance/
│   │       └── performance_service.dart
│   ├── network/
│   │   ├── api_endpoints.dart
│   │   ├── app_services.dart
│   │   ├── check_internet_service.dart
│   │   ├── helper_service.dart
│   │   ├── network_error_model.dart
│   │   └── result.dart
│   ├── routes/
│   │   └── config_router.dart
│   ├── storage/
│   │   ├── secure_storage_service.dart
│   │   ├── session_model.dart
│   │   └── shared_preference_service.dart
│   ├── theme/
│   │   ├── app_color.dart
│   │   └── app_font_size.dart
│   ├── utils/
│   │   ├── app_globals.dart
│   │   ├── app_language.dart
│   │   ├── constants.dart
│   │   ├── assets_path/
│   │   │   ├── app_icons_path.dart
│   │   │   ├── app_icons_svg_path.dart
│   │   │   └── app_images_path.dart
│   │   ├── enums/
│   │   │   └── app_status.dart
│   │   ├── extensions/
│   │   │   ├── context_extension.dart
│   │   │   ├── datetime_extension.dart
│   │   │   ├── double_extension.dart
│   │   │   ├── string_extension.dart
│   │   │   └── widget_extension.dart
│   │   ├── helpers/
│   │   │   ├── app_logger.dart
│   │   │   ├── date_helper.dart
│   │   │   ├── debounce_helper.dart
│   │   │   ├── endpoint_helper.dart  # only when Performance is selected
│   │   │   ├── format_helper.dart
│   │   │   ├── snackbar_helper.dart
│   │   │   └── validation_helper.dart
│   │   └── validators/
│   │       ├── form_validators.dart
│   │       ├── validation_messages.dart
│   │       └── validators.dart
│   └── widgets/
│       ├── app_button.dart
│       ├── app_images.dart
│       ├── app_input_text.dart
│       ├── app_label.dart
│       ├── loading_more_widget.dart
│       └── loading_widget.dart
├── features/
│   ├── splash_screen/
│   │   ├── view/splash_screen.dart
│   │   └── viewmodel/
│   │       ├── splash_view_model_cubit.dart
│   │       └── splash_view_model_state.dart
│   ├── home_screen/
│   │   ├── view/home_screen.dart
│   │   └── viewmodel/
│   │       ├── home_view_model_cubit.dart
│   │       └── home_view_model_state.dart
│   ├── notification/             # only when FCM is selected
│   │   ├── model/push_message.dart
│   │   ├── repository/notification_repository.dart
│   │   └── viewmodel/
│   │       ├── notification_view_model_cubit.dart
│   │       └── notification_view_model_state.dart
│   └── auth/
│       ├── model/
│       │   └── auth_model.dart
│       ├── repository/
│       │   └── auth_repository.dart
│       ├── view/
│       │   └── login_screen.dart
│       └── viewmodel/
│           ├── auth_view_model_bloc.dart
│           ├── auth_view_model_event.dart
│           └── auth_view_model_state.dart
├── localization/
│   ├── english.dart
│   ├── khmer.dart
│   └── language.dart
├── shared/
│   └── mixins/
│       └── pagination_mixin.dart
├── main_sit.dart
├── main_uat.dart
├── main_preprod.dart
├── main_prod.dart
└── main.dart

test/
├── app_test.dart
├── startup_home_test.dart
├── network_test.dart
├── secure_storage_test.dart
├── analytics_test.dart           # only when Analytics is selected
├── performance_test.dart         # only when Performance is selected
├── test_config.json
└── utils_test.dart
```

Create a directory or file only when it is requested or the project needs it; do not generate empty implementation files just to fill the tree. Never create a `demo_product` feature or other demo/sample features.

## Templates

`templates/` (relative to the skill root) holds a working version of every file in the tree, at the same path: `templates/lib/core/network/app_services.dart` is the starter for `lib/core/network/app_services.dart`. The original templates are retained; the revised package has not been analyzed with Flutter in this environment. **The templates are the source of truth for class names, method signatures, and wiring;** this file gives the responsibilities and rules. Read a template before you describe, copy, or review its file.

- When you create a file from the tree, copy its template and adapt names, endpoints, and keys to the project. Do not write your own version from scratch.
- Copy the local files a template imports too, or check that the project already has them. For example, `app_services.dart` needs `config_reader.dart`, `constants.dart`, `app_logger.dart`, `check_internet_service.dart`, `helper_service.dart`, `network_error_model.dart`, `result.dart`, and the secure storage service.
- Add packages as described in [Package versions](#package-versions). Raise the project's `environment: sdk:` constraint only if it is lower than the snippet's; never lower it, because that changes the Dart language version and can break existing code.
- The templates contain example values: `example.com` hosts, the `auth/login` endpoint, the `accessToken`/`access_token` response keys, the colors in `app_color.dart`, and the starter Home screen in `features/home_screen/` (replace business content only when supplied). Replace them with the project's real values, or tell the user which ones still need replacing.
- `templates/lib/main.dart` and `templates/lib/core/routes/config_router.dart` wire up the auth feature. When auth is not added, remove all of it so they compile without `features/auth/`:
  - in main.dart: remove the auth imports, providers and expiration callback when not required; retain flutter_bloc for splash/home Cubits and adapt startup initialization for the auth-free app.
  - in config_router.dart: remove auth-only routes, signed-in checks and logout composition; retain the splash startup gate and startupReady listener. Adapt HomeScreen to omit logout. Retain flutter_bloc because splash/home use Cubits.
- When FCM is not selected, leave out `core/fcm_services/fcm_config/`, `features/notification/`, `test/notification_test.dart`, `firebase_messaging` and `flutter_local_notifications`, and their fields and wiring in main.dart (`fcm`, `notifications`, `localNotifications`, `_syncNotifications`, `beforeLogout`).
- When Crashlytics is not selected, leave out `core/fcm_services/crash_reporting/`, `test/crash_reporting_test.dart`, `firebase_crashlytics` and the `CrashReportingService.initialize()` call in main.dart.
- When Analytics is not selected, leave out `core/fcm_services/analytics/`, `test/analytics_test.dart`, `firebase_analytics`, the `AnalyticsService` calls in main.dart and `auth_view_model_bloc.dart`, and the `observers` argument in main.dart.
- When Performance is not selected, leave out `core/fcm_services/performance/`, `endpoint_helper.dart`, `test/performance_test.dart`, `firebase_performance` and the `PerformanceService.initialize()` call in main.dart, and let `AppService._request` return `_dio.request` directly.
- When none of the four Firebase services is selected, also leave out `firebase_setup.dart` and `firebase_core`. For a service that is left out, remove its getter and checks from `config_reader.dart`, its key from the four config files, and its assertion from `flavor_guard_test.dart`.
- In an existing project, use the templates as the reference for missing files and for reviews; do not overwrite the project's own files with them.

### Tests

`templates/test/` checks the behavior this skill requires: translations and Khmer text, API dates, pagination, currency, startup and language switching, storage recovery, session expiry, and the offline / server-down / timeout messages.

- Copy a test file only when the project has every file it imports. In a partial copy (for example only `core/utils/`), skip the other test files instead of leaving imports to files that do not exist.

- Replace `your_app` in the `package:your_app/...` imports with the `name:` in `pubspec.yaml`.
- Run `flutter test` (local tests only; the network groups skip with a message) and `flutter test --dart-define-from-file=test/test_config.json` (everything). `test_config.json` points the app at local test servers on `127.0.0.1`; change its port if 8765 or 8766 is taken. The network groups share those ports, so they stay in one file.
- When the app has no login, adapt the auth groups in app_test.dart and network_test.dart and startup_home_test.dart assertions to the auth-free route contract; preserve startup and local screen tests.
- The auth tests encode the template labels Login, Login successful and Home. Update matching tests when changing screen text.
- A test passing is evidence only for what it asserts. Before changing a test to make it pass, check that the behavior it expects is what the user should see.

### Package versions

The skill has no fixed package versions. `templates/pubspec_snippet.yaml` only names the packages; `flutter pub add` chooses the newest release that fits the project's Flutter version and writes the real number to `pubspec.yaml`:

1. After copying the templates (or before, with `--packages dio go_router`), run `python3 scripts/plan_dependencies.py --project TARGET`. It reads the project's Dart version, `pubspec.yaml`, `pubspec.lock` and imports, and changes nothing. Use `--flutter "fvm flutter"` for FVM projects.
2. `KEEP`: the project has the package. Never upgrade, downgrade or re-add it without asking.
3. `ADD`: run the printed `flutter pub add` command. It has no version numbers, so a new `flutter create` project gets the newest versions that work together, also new major versions. Commit `pubspec.lock` in apps.
4. Run the script again. It compares the result with `scripts/tested_versions.json`, the oldest and newest versions the templates were tested with. `CHECK`: tell the user and decide before continuing. For a different major version, keep the project's version and adapt the copied code to it.
5. Run `flutter analyze` and the tests. If a newer release breaks the templates, first adapt the code to it. If that is not a small change, use the newest tested version for that package: the script prints it with `--tested --packages NAME` while the package is not declared yet, for example `go_router@^18.2.1`. Tell the user.

Do not use `any` in a project, except for `intl` and the two `*_platform_interface` test packages, whose versions follow other packages. When the full fixture validation passes with newer versions, update `scripts/tested_versions.json`; the fixture always uses the newest ones.

### Requirements

- **SDK:** the packages and templates need **Dart 3.12+ (Flutter 3.44+)**; `flutter_local_notifications` 23 sets that floor, and without FCM it is Dart 3.10+ (Flutter 3.38+) from `go_router` 17. The splash, notification and auth viewmodels use private named parameters (Dart 3.12); the rest of the template code needs Dart 3.7+ (wildcard `_` parameters, sealed classes, switch expressions, `Color.withValues`).
- **Platforms:** `flutter_secure_storage` needs **Android `minSdk` 24** and **iOS 13**. New projects already meet this. In an existing project, check `minSdk` in `android/app/build.gradle(.kts)` and the iOS deployment target, and raise them (telling the user) before adding the package. The iOS target is `platform :ios` in `ios/Podfile` when the project uses CocoaPods, and `IPHONEOS_DEPLOYMENT_TARGET` in `ios/Runner.xcodeproj/project.pbxproj` otherwise (new projects use Swift Package Manager and have no Podfile; do not create one).
- **Android backup:** set `android:allowBackup="false"` on `<application>` in `android/app/src/main/AndroidManifest.xml`. Android Auto Backup otherwise restores the encrypted tokens without their Keystore key, and every read fails with `InvalidKeyException` (see the `flutter_secure_storage` README). If the app needs backups for other data, exclude this plugin's files with backup rules instead (`fullBackupContent` and, for Android 12+, `dataExtractionRules`), and tell the user which option you chose.

Check `environment: sdk:` in the project's `pubspec.yaml` first. For an older SDK, ask the user whether to upgrade. If not, run `flutter pub add` with the package names only, so pub chooses older versions that the SDK supports (for `go_router`, an older major; fix any renamed API that `flutter analyze` reports), and for Dart below 3.7 adapt the copied code (`(_, __)` instead of `(_, _)`, `withOpacity` instead of `withValues`).

## Folder responsibilities and rules

### `assets/` (project root)

Static files registered in `pubspec.yaml` under `flutter: assets:`: `app_logo/`, `icons/` (PNG), `images/`, `svgs/`. Every asset path used in code is a constant in `lib/core/utils/assets_path/`; do not hard-code asset strings in widgets.

### `lib/core/`

App-wide infrastructure that is not owned by one feature.

#### `configs/`: environment configuration

See [flavor-configuration.md](flavor-configuration.md) for the four Dart environments, native flavor alignment and configuration keys. The original `production` enum and env_key remain compatible; native CLI flavor is `production` on Android and `prod` on iOS. Never bundle the JSON files as assets or store secrets in Dart defines.

#### `fcm_services/`: Firebase services

Holds one folder per Firebase service: `fcm_config/`, `analytics/`, `crash_reporting/` and `performance/`. Create only the folders of the selected services. `firebase_setup.dart` stays in `configs/`, because all of them use it. A project that still has these folders directly in `core/` keeps working: move them only when asked, and then update every import.

#### `fcm_services/fcm_config/`: Firebase Cloud Messaging

See [fcm-configuration.md](fcm-configuration.md). Use the official Firebase packages; startup is disabled by default until the real per-environment registration is provided. `LocalNotificationService` shows pushes that arrive while the app is open.

#### `fcm_services/crash_reporting/`: Firebase Crashlytics

See [crashlytics-configuration.md](crashlytics-configuration.md). `CrashReportingService` sends uncaught errors from release builds when `crashlytics_enabled` is true. `configs/firebase_setup.dart` starts Firebase once for every Firebase service.

#### `fcm_services/analytics/`: Google Analytics for Firebase

See [analytics-configuration.md](analytics-configuration.md). `AnalyticsService` reports screens under their route `name` and a few events when `analytics_enabled` is true.

#### `fcm_services/performance/`: Firebase Performance Monitoring

See [performance-configuration.md](performance-configuration.md). `AppService` sends every request through `PerformanceService.measure`, which reports its response time from release builds when `performance_enabled` is true.

#### `network/`: API configuration and networking

`ApiEndPoint` (endpoint paths), `AppService` (the single place that sends HTTP requests with `dio`), `CheckInternetService`, `helper_service.dart` (network-only helpers: `HttpMethods`, `HttpResponse`, `getToken()`; not a catch-all), `NetworkErrorModel`, and `Result<T>` (`Success` / `Failure`), which every network call and repository returns.

Rules:

- Treat every 2xx status as success, not only 200.
- Send the request body consistently for POST, PUT, and DELETE (`formData` when uploading, otherwise `data`). Send `Content-Type: application/json` only when there is a JSON body, never on `FormData` requests.
- On `DioException` with a response, parse the server's error body with `NetworkErrorModel.fromJson`, so callers can tell 401/4xx/5xx apart from connectivity failures.
- When the connection itself failed (timeouts, connection errors), ask `CheckInternetService.check()` why, and report what is actually wrong:
  - the API host answers → a timeout is "Request timed out" (`codeTimeout`); anything else is an unknown error;
  - the API host does not answer but the internet does → "Server unavailable" (`codeServerUnavailable`), never "No internet";
  - nothing answers → "No internet" (`codeNetwork`).
- `CheckInternetService` tries the app's own host first, then several public endpoints from different providers, so one site being blocked in a region does not make the device look offline. Keep more than one provider in `publicEndpoints`. It shares one check between concurrent failures and reuses the result for a few seconds.
- For exceptions outside Dio, return an unknown error and log only sanitized diagnostic metadata; raw exceptions can contain credentials.
- **Expired sessions:** an authenticated 401 invokes the single-flight refresh flow when configured. A documented definitive refresh rejection or missing adapter/refresh token clears the session once; transient failures preserve it. Login/register/forgot-password use authenticated: false and never refresh.
- **Token refresh:** see [token-refresh.md](token-refresh.md) for the actual v1.4 templates, contract-neutral adapter, conditional secure token rotation, one safe GET replay, migration and regression tests. Do not invent endpoints or payloads.
- Reuse one configured `Dio` instance; add interceptors (auth, logging) there.
- Never log tokens, passwords, or full request bodies.

#### `routes/`: navigation

`config_router.dart` holds `AppRoutes` (the route paths) and `ConfigRouter.createRouter()`, the app's one `GoRouter`. `MyApp` creates it once in its `State`, passes it to `MaterialApp.router`, and disposes it; never create a router in `build`, because that resets navigation. This folder is the only place where one feature reaches another feature's screen: features navigate by path, and only `config_router.dart` imports their screens.

Rules:

- Add a screen by adding its path to `AppRoutes` and a `GoRoute` to `createRouter()`. Navigate with `context.go(AppRoutes.x)` to replace the stack (a flow has ended), `context.push(AppRoutes.x)` when Back should return, and `context.pop()` to go back. Do not hard-code path strings at call sites.
- Pass ids in the path (`/products/:id`, read with `state.pathParameters['id']`) or the query. Use `extra` only for values that cannot be in a URL: it is lost on deep links and web reloads.
- The synchronous router redirect gates all routes on startupReady first; then signed-in state determines Home or Login. It re-runs when startupReady or SecureStorageService.signedIn changes. Add other guards (e.g. onboarding) only when required.
- For a custom transition, give that route a `pageBuilder` returning a `CustomTransitionPage`; otherwise routes use the platform's default. Bottom tabs that keep their own stacks use `StatefulShellRoute.indexedStack`, defined in this file.
- `AppGlobals.navigatorKey` is the router's root navigator key. Use it only where no `BuildContext` exists (for example `AppService.onSessionExpired`).

#### `storage/`: device storage

`SharedPreferenceService` (non-sensitive settings only, never tokens), `SecureStorageService` (Keychain/Keystore, the only home for credentials), and `session_model.dart` (`TokenPair`, `SessionSnapshot`).

Rules:

- Call `SecureStorageService.init()` after `SharedPreferenceService.init()`: on the first launch after install it clears Keychain data left by a previous install. Never log stored values.
- When storage cannot be read or written (for example after an Android backup restore), `SecureStorageService` wipes it and the user starts signed out. Keep that recovery when you change the service; the `allowBackup` setting in "Requirements" prevents the problem in the first place.
- **Adding `SecureStorageService` to an app that is already released:** `init()` treats a missing first-launch flag as a fresh install, so every user upgrading from a version without the flag is signed out once. Tell the user before adding it. If the old version stored tokens somewhere else (often `shared_preferences`), move them into `SecureStorageService` after `init()` in the same release and delete the old copies; this also avoids the sign-out.
- Existing projects that keep these files in `shared/` can stay as they are; move them only when asked. Moving does not change the storage keys, so users stay signed in.

#### `theme/`: visual design tokens

`AppColors` and `AppFontSizes`. Add theme data and theme extensions here as the app grows (for example `app_theme.dart`).

#### `utils/`: general-purpose utilities not tied to a feature

`app_globals.dart` (navigator key, current language code), `app_language.dart` (current locale and language switching), `constants.dart` (error codes and default messages), and the `assets_path/`, `enums/`, `extensions/` (one file per extended type), `helpers/`, and `validators/` folders.

Rules:

- **One home per behavior.** Validation logic lives in `validators/`; date formatting in `date_helper.dart`; number and currency formatting in `format_helper.dart`; snackbars in `snackbar_helper.dart`. Extensions and `validation_helper.dart` delegate to that home instead of re-implementing it, and use the same defaults (for example the same currency symbol).
- Prefer `intl` (`DateFormat`, `NumberFormat`) over hand-written formatting when the project already depends on it.
- **No hard-coded user-facing text.** Messages in `core/` (error messages, validation messages, date words such as "Today", widget defaults such as a search hint) go through localization.
- Display formats follow the app language; formats sent to an API use a fixed locale (`en_US`).
- **API dates carry their timezone.** `DateHelper.formatApi` sends ISO 8601 in UTC (`2026-03-24T07:30:00.000Z`) and `DateHelper.parseApi` reads API dates back into local time for display. If the API documents another format, change it in `DateHelper` only, and never send local time without an offset.
- Format money with the currency's own decimals: `FormatHelper.currency(value, decimals: 0)` for the riel (`៛1,000`), 2 for dollars.
- Units shown to users (`km`, `m`, `min`) are translation keys too, like the date words.
- Validate phone numbers with `Validators.isPhone`, which accepts spaces, dashes and a leading `+` (`+855 12 345 678`), and send `Validators.normalizePhone(value)` to the API.
- Text processing must work for Khmer. Use Unicode-aware regexes (`\p{L}\p{M}\p{N}` with `unicode: true`) instead of `\w`, which matches ASCII only and would delete Khmer letters and vowel signs.
- Keep mutable global state in `AppGlobals` to the minimum.
- Helpers that hold timers or resources (for example `DebounceHelper`) expose `cancel()`/`dispose()`.

#### `widgets/`: reusable app-wide UI widgets

`AppButton`, `AppImage` (network, asset, and SVG images), `AppInputText`, `AppLabel`, `LoadingWidget`, `LoadingMoreWidget`. Use `AppColors` and `AppFontSizes` for defaults instead of hard-coded colors and sizes; add a token when no existing one fits. Leave text color unset unless a design requires one, so text follows the theme (including dark mode). Give sign-in fields `autofillHints` inside an `AutofillGroup`, as `login_screen.dart` does, so password managers work.

### `lib/features/`

Organizes the application by business feature. Each feature owns its screens, state, data models, and data access code: `model/`, `repository/` (calls `AppService` and returns `Result<T>`), `view/`, and `viewmodel/` (BLoC, split into `_bloc`, `_event`, and `_state` files joined with `part` / `part of`, with sealed event and state classes).

For a new feature named `<feature>`, follow the auth pattern: `lib/features/<feature>/model/<feature>_model.dart`, `repository/<feature>_repository.dart`, `view/<feature>_screen.dart`, and `viewmodel/<feature>_view_model_{bloc,event,state}.dart`. Create only the subfolders the feature needs. Provide repositories with `RepositoryProvider` and inject them into blocs with `BlocProvider` (`context.read<Repository>()`) in `main.dart` or at the feature's entry route.

Rules for `auth/`:

- Save tokens only after a 2xx response that contains a non-empty access token; a 2xx without one is a failure.
- The first Flutter screen is SplashScreen; after secure session restoration the router opens HomeScreen or LoginScreen. Do not import either screen into the auth feature. See [startup-home.md](startup-home.md).
- Login, logout, and an expired session only save or clear the tokens. `SecureStorageService.signedIn` changes, and the router's redirect replaces the stack with the right screen, so Back never returns to login. Do not navigate after them yourself. **Logout** from any screen: `context.read<AuthViewModelBloc>().add(AuthLogoutRequested())`.
- If saving the tokens fails, the login fails and nothing stays saved; never report success without stored tokens.

### `lib/localization/`

`english.dart` and `khmer.dart` hold the translation maps; `language.dart` registers them by locale and provides `Language.tr`. In widgets, use `context.tr(key)` (from `context_extension.dart`): it reads the locale from `Localizations`, so the widget rebuilds when the language changes. Use `Language.tr(key)` only outside widgets (validators, error messages), where the text is read when it is shown. Change the language with `AppLanguage.setLanguage(code)`.

The wiring lives in `templates/lib/main.dart`: `flutter_localizations`, `MaterialApp.router` inside a `ValueListenableBuilder` on `AppLanguage.locale` with `supportedLocales` and `localizationsDelegates`, and `initializeDateFormatting()` before `AppLanguage.init()`. Without `supportedLocales`, Flutter silently falls back to `en_US`.

Rules:

- All maps contain the same keys, and every value is actually translated. If you cannot produce a reliable translation for a new key, add your best attempt and tell the user which keys need a native speaker's check.
- Look up keys exactly as defined (keys are lowercase, for example `"loading"`, not `"Loading"`).
- Locale identifiers in `language.dart` match `AppLanguage.supportedLocales` (Khmer is `km_KH`, not `kh_KH`).
- Use whichever localization approach the project already uses. With easy_localization, do not copy `context.tr` from `context_extension.dart`: it clashes with easy_localization's own `context.tr()`. With GetX `Translations`, follow the note in `language.dart`. Do not add GetX unless explicitly requested.

**Adding a language** (for example Chinese, `zh_CN`):

1. Create `lib/localization/chinese.dart` with `const Map<String, String> trZH` containing every key in `english.dart`.
2. In `language.dart`, add `'zh_CN': trZH` to `keys` and `'zh': 'zh_CN'` to the language-code map.
3. In `app_language.dart`, add `Locale('zh', 'CN')` to `supportedLocales`.
4. Check that `flutter_localizations` supports the locale (most do); `initializeDateFormatting()` already loads date data for every locale.

### `lib/shared/`

Code shared across multiple features that is not app-wide infrastructure: the pagination mixin. Storage services belong in `core/storage/`.

Rules:

- `PaginationMixin` computes `hasMore` after adding the new items. When the API returns a total, set `totalItem` first; when it does not, leave it at 0 and set `perPage` to the page size you request, so a full page means there may be more.
- Keep feature-specific code inside its owning feature.

### Import direction

- Nothing imports from `features/` except `main.dart` and `core/routes/`.
- A feature does not import another feature's files. Move what both need to `shared/`, or to `core/` if it is infrastructure.
- `core/` never imports `shared/`; `shared/` and features may import `core/`. Inside `core/`, `network/`, `routes/` and `utils/` may use `storage/`, but `storage/` never imports `network/`: session data classes (`TokenPair`, `SessionSnapshot`) live in `storage/session_model.dart` for that reason. `core/` and `localization/` may import each other. Keep these imports few and purposeful.
- The rest of `core/` reaches a feature only through a callback set in `main.dart` (for example `AppService.onSessionExpired`), never by importing it.

### `lib/main.dart`

Application entry point; keep only startup orchestration here. Follow the order in main.dart: binding, ConfigReader, optional crash reporting, preferences, date formatting and AppLanguage, session expired handler, optional verified Firebase initialization, and runApp. SplashViewModelCubit subsequently runs SecureStorageService.init before the router opens Home or Login. MyApp holds and disposes the router. Move substantial implementation into services and configuration classes.

## Dependencies used by the templates

Add a package only when the code being created needs it, and explain why:

| Package | Used by |
| --- | --- |
| `flutter_bloc` | `features/*/viewmodel/` |
| `dio` | `core/network/` |
| `shared_preferences` | `core/storage/` |
| `flutter_secure_storage` | `core/storage/` (access and refresh tokens) |
| `flutter_localizations` (SDK) | `main.dart` (Material/Cupertino text for `km_KH`) |
| `intl` | date and number formatting; declare it as `intl: any`, because `flutter_localizations` pins its version |
| `cached_network_image`, `flutter_svg` | `core/widgets/app_images.dart` |
| `firebase_core` | `core/configs/firebase_setup.dart`, only when a Firebase service is selected |
| `firebase_messaging` | `core/fcm_services/fcm_config/`, only when FCM is selected |
| `firebase_crashlytics` | `core/fcm_services/crash_reporting/`, only when Crashlytics is selected; needs native setup |
| `firebase_analytics` | `core/fcm_services/analytics/`, only when Analytics is selected; needs native setup |
| `firebase_performance` | `core/fcm_services/performance/`, only when Performance is selected; needs native setup |
| `flutter_local_notifications` | `core/fcm_services/fcm_config/local_notification_service.dart`, only when FCM is selected; needs native setup |
| `go_router` | `core/routes/config_router.dart`, and `context.go` / `context.push` in screens |

`templates/test/secure_storage_test.dart` also needs `flutter_secure_storage_platform_interface` and `plugin_platform_interface` as dev dependencies (in the snippet) to fake the platform.

`Result<T>` in `core/network/result.dart` replaces `dartz`'s `Either`: it uses Dart 3 sealed classes and needs no package. An existing project that already uses `dartz` keeps it (rule 7).

Do not add `http` for the internet check when `dio` is present. The updated full scaffold includes official Firebase packages; partial changes should add only those of the selected services. No other notification or permission packages without need. If code imports `bloc` or `meta` directly, declare them in `pubspec.yaml`.

## Detailed architecture guardrails

1. **Inspect before changing.** Check the existing `pubspec.yaml` (including the SDK constraint), platform minimums, `lib/` tree, state-management approach, routing, dependency-injection setup, and naming conventions before scaffolding or moving files.
2. **Preserve working code.** Do not overwrite, delete, or move existing files without checking their imports and references. Make the smallest safe change.
3. **Follow the reference structure.** Use the target tree as the default organization, but do not force unrelated files into these folders.
4. **Keep feature ownership clear.** Authentication logic belongs in `features/auth/`; product logic belongs in its own feature folder. Follow the import direction above.
5. **Keep `core/` generic.** A component belongs in `core/` only if it is genuinely app-wide infrastructure.
6. **Avoid catch-all folders, files, and duplicates.** Do not put unrelated classes into `helper_service.dart`, `utils/`, or `shared/` simply because they are convenient, and do not implement the same behavior in two places.
7. **Use the project's existing conventions.** In an existing project, keep its state-management, routing, networking, result-type, and localization libraries; do not add GetX, BLoC, Provider, Riverpod, or another package it does not use unless explicitly requested. If its stack differs from the templates, follow the folder layout and adapt the templates to its stack. In a new project, or one that has not chosen yet, use the templates' stack (`flutter_bloc`, `dio`, `Result<T>`).
8. **Use clear Dart naming.** Use `snake_case.dart` for filenames, `UpperCamelCase` for classes, and `lowerCamelCase` for enum values and constants. Check spelling of filenames. In an existing project, keep the names it already has (for example `laoding_widget.dart` or `share_preferences_service/`) unless the user asks for a rename; use the tree's names for new files.
9. **Do not add dependencies by default.** Only modify `pubspec.yaml` when a requested feature requires a package, and explain why.
10. **Never commit secrets.** No tokens, private keys, or passwords in config JSON, Dart constants, or logs.
11. **Update imports after moves.** Run formatter and relevant static checks/tests after structural changes when the environment permits.
12. **Do not invent implementations.** If the user asks only for folders, create folders (using a tracked placeholder such as `.gitkeep` only if necessary) and no Dart files. Code copied from `templates/` is not invented; business logic the templates do not contain (real endpoints, models, business rules, token refresh contracts) comes from the user or the API documentation, not from guesses.
13. **Report the result.** Summarize created, moved, and unchanged files; list template placeholders that still need real values; list commands/checks run; clearly disclose checks that could not be run.

## Detailed implementation sequence

When asked to create or apply this structure:

1. Inspect the repository root, `pubspec.yaml`, platform settings, and the current `lib/` directory.
2. Compare the current tree with the target structure above.
3. Present or apply a minimal plan, depending on the user's instruction and the agent's permissions.
4. Create only missing directories and requested starter files.
5. For starter files, copy them from `templates/` (see "Templates") and follow the project's existing style.
6. If moving existing files, update all affected imports and references.
7. Run:
   - `dart format lib`
   - `flutter analyze`
   - `flutter test`, and `flutter test --dart-define-from-file=test/test_config.json` when the network tests are present.
8. Review the final directory tree and report any differences from the reference layout.

## Expected behavior

- For a **new project**, scaffold the target directories and copy the templates the app needs to start: `main.dart`, `core/configs/`, `core/network/`, `core/routes/`, `core/theme/`, the `core/utils/` files they import, `core/storage/`, `localization/`, and `test/`. Delete the `test/widget_test.dart` that `flutter create` generates: its counter test fails against the templates' `main.dart`. Add the auth feature only when the app has login, and set `android:allowBackup="false"` when you add the secure storage service. Tell the user the matching native flavor, Dart entrypoint and config file command from the flavor reference.
- For an **existing project**, adapt the current code safely; do not blindly recreate the tree or replace established architecture.
- For a **new feature**, add the feature under `lib/features/<feature_name>/` following the auth file-naming pattern, and create only the subfolders it needs.
- For a **new core file**, place it in the matching `core/` subfolder using the tree's filename when one exists, starting from its template.
- For a **structure review**, compare the actual tree with the target tree and the templates, and report missing, extra, misplaced, duplicated, or misspelled items before making changes.

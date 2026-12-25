# Splash and Home feature modules

New projects use `features/splash_screen/`, `features/home_screen/` and the
existing `features/auth/` by default. Existing projects should merge only
requested files, preserve screen names if already established and avoid duplicate
routes. BLoC/Cubit serves as ViewModel; ViewModel state is immutable.
No API/repository/model layer is generated for local screens without a data need.

## Startup flow

1. In `mainCommon`, initialize bindings, validate the explicit environment and
   native flavor, initialize preferences and localization, and verify optional
   Firebase configuration. Configuration errors fail closed before the app mounts.
2. Create `MyApp` and its single router. Start `SplashViewModelCubit` after the
   first frame to restore the credential record through `SecureStorageService.init`.
   No fixed delay or fake token check. A local secure-record presence check is
   not backend authentication; the existing API 401 and refresh flow handles expiry.
3. While loading or failed, the router keeps every route at `/splash`; a
   retry button calls the same initialization callback, without concurrent attempts.
   Startup longer than 10 seconds counts as failed (`timeout` on
   `SplashViewModelCubit`), so stuck device storage never spins forever. This is
   a limit, not a delay; storage that stays stuck needs an app restart.
4. On readiness, GoRouter routes to `/` for signed-in users or `/login` otherwise.
   The initial deep link is intentionally not replayed automatically; add an
   allowlisted, authorization-aware policy only if required.
5. Start FCM listeners after restoration and dispose them with the widget. Ask for
   notification permission after sign-in, not on the splash.
   Authentication, refresh, logout and expiration remain owned by existing services;
   the splash ViewModel does not read raw credentials or navigate directly.

## Home

`HomeScreen` is a localized, responsive authenticated landing screen with
English/Khmer language choices and logout. It uses local layout constraints,
SafeArea, a scrollable layout and a maximum content width. `HomeViewModelCubit`
handles asynchronous language changes and errors while `AppLanguage` remains
the locale authority. The router supplies the logout callback using the existing
Auth BLoC; Home does not import the auth feature. No fake business records,
backend API paths or empty repository/model directories are included.

Adapt logo, copy and actual business content to the user's requirements. Replace
the starter icon with supplied brand assets if desired. This is the Flutter
in-app splash, not native Android launch screen or iOS LaunchScreen assets.

## Regression tests

Run `flutter test test/startup_home_test.dart test/app_test.dart` on a compatible
SDK. Test startup success with and without saved credentials, startup retry, startup timeout,
protected navigation during startup, duplicate initialization and disposal,
English/Khmer switching, layout at compact and wide sizes, and logout.
The fixture runner includes this suite without accessing external services.

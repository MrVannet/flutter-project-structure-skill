import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/configs/config_reader.dart';
import 'core/configs/environment.dart';
import 'core/fcm_services/analytics/analytics_service.dart';
import 'core/fcm_services/crash_reporting/crash_reporting_service.dart';
import 'core/fcm_services/fcm_config/fcm_service.dart';
import 'core/fcm_services/fcm_config/local_notification_service.dart';
import 'core/fcm_services/performance/performance_service.dart';
import 'core/network/app_services.dart';
import 'core/routes/config_router.dart';
import 'core/theme/app_color.dart';
import 'core/utils/app_globals.dart';
import 'core/utils/app_language.dart';
import 'features/auth/repository/auth_repository.dart';
import 'features/auth/viewmodel/auth_view_model_bloc.dart';
import 'features/notification/repository/notification_repository.dart';
import 'features/notification/viewmodel/notification_view_model_cubit.dart';
import 'features/splash_screen/viewmodel/splash_view_model_cubit.dart';
import 'features/splash_screen/viewmodel/splash_view_model_state.dart';
import 'core/storage/secure_storage_service.dart';
import 'core/storage/shared_preference_service.dart';

/// Legacy entrypoint kept for local tests. For device builds use `main_<flavor>.dart`.
Future<void> main() => mainCommon();

Future<void> mainCommon({Environment? expectedEnvironment}) async {
  WidgetsFlutterBinding.ensureInitialized();
  ConfigReader.initialize(expectedEnvironment: expectedEnvironment);
  await CrashReportingService.initialize();
  await AnalyticsService.initialize();
  await PerformanceService.initialize();
  await SharedPreferenceService.init();
  await initializeDateFormatting();
  AppLanguage.init();
  AppService.onSessionExpired = _onSessionExpired;
  final fcm = await FcmService.initialize();
  final notifications = fcm == null
      ? null
      : NotificationViewModelCubit(
          requestPermission: fcm.requestPermission,
          getToken: fcm.getToken,
          repository: NotificationRepository(),
        );
  final localNotifications = fcm == null ? null : LocalNotificationService();
  await localNotifications?.initialize(onTap: fcm!.queueTap);
  runApp(
    MyApp(
      fcm: fcm,
      notifications: notifications,
      localNotifications: localNotifications,
    ),
  );
}

/// A definitive refresh rejection (or no-refresh fallback) ended the session. The tokens are already cleared, so the router
/// shows the login screen; only the auth state is reset here.
void _onSessionExpired() {
  final context = AppGlobals.navigatorKey.currentContext;
  if (context == null) return;
  context.read<AuthViewModelBloc>().add(AuthSessionExpired());
}

class MyApp extends StatefulWidget {
  final FcmService? fcm;

  /// Null when push is off for this environment. Closed by this widget.
  final NotificationViewModelCubit? notifications;

  /// Shows pushes that arrive while the app is open. Null when push is off.
  final LocalNotificationService? localNotifications;

  // Optional callback for isolated tests or approved app-specific startup.
  final Future<void> Function()? initializeSession;
  const MyApp({
    super.key,
    this.fcm,
    this.notifications,
    this.localNotifications,
    this.initializeSession,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final SplashViewModelCubit _splash;
  // The notifier is a router bridge; the Cubit owns startup state.
  final ValueNotifier<bool> _startupReady = ValueNotifier(false);
  late final StreamSubscription<SplashViewModelState> _startupSubscription;
  late final GoRouter _router;
  bool _wasSignedIn = false;

  @override
  void initState() {
    super.initState();
    _splash = SplashViewModelCubit(
      initialize: widget.initializeSession ?? SecureStorageService.init,
    );
    _router = ConfigRouter.createRouter(
      startupReady: _startupReady,
      observers: AnalyticsService.navigatorObservers,
    );
    _startupSubscription = _splash.stream.listen((state) {
      if (!mounted) return;
      _startupReady.value = state == SplashViewModelState.ready;
      if (_startupReady.value && widget.fcm != null) {
        // Start listeners only once session restoration has completed.
        unawaited(
          widget.fcm!.start(
            onForeground: (message) =>
                widget.notifications?.onForegroundMessage(
                  title: message.notification?.title,
                  body: message.notification?.body,
                  data: message.data,
                ),
            onTokenRefresh: widget.notifications?.onTokenChanged,
          ),
        );
      }
    });
    // Ends when the cubit is closed in dispose().
    widget.notifications?.messages.listen(
      (message) => widget.localNotifications?.show(
        title: message.title,
        body: message.body,
        data: message.data,
      ),
    );
    _startupReady.addListener(_syncNotifications);
    SecureStorageService.signedIn.addListener(_syncNotifications);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_splash.start());
    });
  }

  /// Registers for pushes once the user is signed in, on Home rather than on
  /// the splash, and stops when the session ends.
  void _syncNotifications() {
    final notifications = widget.notifications;
    if (notifications == null || !_startupReady.value) return;
    final wasSignedIn = _wasSignedIn;
    _wasSignedIn = SecureStorageService.signedIn.value;
    if (_wasSignedIn) {
      unawaited(notifications.onSignedIn());
    } else {
      notifications.onSignedOut();
      if (wasSignedIn) unawaited(widget.localNotifications?.clear());
    }
  }

  @override
  void dispose() {
    SecureStorageService.signedIn.removeListener(_syncNotifications);
    if (widget.notifications != null) {
      unawaited(widget.notifications!.close());
    }
    unawaited(_startupSubscription.cancel());
    _router.dispose();
    _startupReady.dispose();
    unawaited(_splash.close());
    if (widget.fcm != null) unawaited(widget.fcm!.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>(create: (_) => AuthRepository()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<SplashViewModelCubit>.value(value: _splash),
          BlocProvider<AuthViewModelBloc>(
            create: (context) => AuthViewModelBloc(
              context.read<AuthRepository>(),
              beforeLogout: widget.notifications?.beforeLogout,
            ),
          ),
        ],
        // Rebuilds the app when AppLanguage.setLanguage() changes the locale.
        child: ValueListenableBuilder<Locale>(
          valueListenable: AppLanguage.locale,
          builder: (context, locale, _) => MaterialApp.router(
            routerConfig: _router,
            locale: locale,
            supportedLocales: AppLanguage.supportedLocales,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            title: 'App',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
            ),
          ),
        ),
      ),
    );
  }
}

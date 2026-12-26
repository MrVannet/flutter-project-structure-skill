import 'package:flutter/foundation.dart' show Listenable, ValueListenable;
import 'package:flutter/widgets.dart' show NavigatorObserver;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/view/login_screen.dart';
import '../../features/auth/viewmodel/auth_view_model_bloc.dart';
import '../../features/home_screen/view/home_screen.dart';
import '../../features/home_screen/viewmodel/home_view_model_cubit.dart';
import '../../features/splash_screen/view/splash_screen.dart';
import '../storage/secure_storage_service.dart';
import '../utils/app_globals.dart';

abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String home = '/';
  static const String login = '/login';
}

/// Composes screens without cross-feature imports in feature views.
///
/// Each route's `name` is its screen name in Google Analytics: use a fixed
/// name, never one with an ID.
abstract final class ConfigRouter {
  static GoRouter createRouter({
    required ValueListenable<bool> startupReady,
    List<NavigatorObserver> observers = const [],
  }) =>
      GoRouter(
        observers: observers,
        navigatorKey: AppGlobals.navigatorKey,
        initialLocation: AppRoutes.splash,
        refreshListenable: Listenable.merge([
          startupReady,
          SecureStorageService.signedIn,
        ]),
        redirect: (context, state) {
          final atSplash = state.matchedLocation == AppRoutes.splash;
          final atLogin = state.matchedLocation == AppRoutes.login;

          // Fail closed while restoring the session, even on a deep link.
          if (!startupReady.value) return atSplash ? null : AppRoutes.splash;
          final signedIn = SecureStorageService.signedIn.value;
          if (atSplash) return signedIn ? AppRoutes.home : AppRoutes.login;
          if (!signedIn && !atLogin) return AppRoutes.login;
          if (signedIn && atLogin) return AppRoutes.home;
          return null;
        },
        routes: [
          GoRoute(
            path: AppRoutes.splash,
            name: 'splash',
            builder: (context, state) => const SplashScreen(),
          ),
          GoRoute(
            path: AppRoutes.home,
            name: 'home',
            builder: (context, state) => BlocProvider(
              create: (_) => HomeViewModelCubit(),
              child: HomeScreen(
                onLogout: () => context
                    .read<AuthViewModelBloc>()
                    .add(AuthLogoutRequested()),
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.login,
            name: 'login',
            builder: (context, state) => const LoginScreen(),
          ),
        ],
      );
}

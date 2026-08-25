import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/firebase_options.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/network/api/maintenance_interceptor.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/currencies.dart';
import 'package:playchess2earn/src/core/theme/providers/theme_data.dart';
import 'package:playchess2earn/src/core/utils/app_observer.dart';
import 'package:playchess2earn/src/core/utils/platform.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/utils/platform_web.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/maintenance/integration/providers.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/application/push_messaging_provider.dart';
import 'package:playchess2earn/src/features/responsible/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/application/providers.dart';
import 'package:playchess2earn/src/features/user/application/referral_claim_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Logger.root.level = Level.ALL;

  await initPlatformSpecifics();
  await _initFirebase();

  runApp(
    ProviderScope(
      observers: [AppObserver()],
      // Deterministic client errors (4xx) won't change on a repeat — retrying
      // them just masks the failure as a perpetual loading state (e.g. a game
      // opened with a non-existent id 404s, and the default backoff would spin
      // for ~10 attempts before settling). Skip retry for those so the error
      // surfaces at once; everything else keeps the default exponential backoff.
      //
      // A declared outage is the same kind of pointless: the platform has said
      // it is down, the maintenance wall is already up saying so, and every
      // provider behind it would otherwise sit in an exponential backoff loop
      // hammering a server that has told us not to. Only the DECLARED case is
      // skipped — an ordinary 5xx still retries, because that is a hiccup and a
      // repeat may well work.
      retry: (retryCount, error) {
        if (error is DioException) {
          final status = error.response?.statusCode;

          if (status != null && status >= 400 && status < 500) {
            return null;
          }

          if (isDeclaredMaintenanceError(error)) {
            return null;
          }
        }

        return ProviderContainer.defaultRetry(retryCount, error);
      },
      overrides: [
        // Wire the network layer's neutral outage contract to the maintenance
        // feature's notifier. Same shape as the session wiring below, and the
        // only place `core/network` and the maintenance feature meet.
        maintenanceReporterProvider.overrideWith(
          (ref) => ref.watch(maintenanceSignalProvider.notifier),
        ),
        // Wire the neutral session contract to the auth feature's implementation.
        // This is the only place auth and shared/infrastructure meet.
        sessionGatewayProvider.overrideWith(
          (ref) => ref.watch(authSessionGatewayProvider),
        ),
        sessionAccessTokenProvider.overrideWith(
          (ref) => ref.watch(authSessionAccessTokenProvider),
        ),
        // Expose the signed-in user via a neutral provider so non-auth
        // features can read it without importing auth/application.
        currentUserProvider.overrideWith(
          (ref) => ref.watch(authControllerProvider.future),
        ),
        // Wire the neutral UserRepository contract to the user feature's
        // concrete implementation.
        userRepositoryProvider.overrideWith(
          (ref) => ref.watch(userUserRepositoryProvider),
        ),
      ],
      child: TranslationProvider(
        child: const _EagerInitialization(child: ChessApp()),
      ),
    ),
  );
}

/// Initialise Firebase and register the background push handler. Optional infra:
/// a misconfiguration (or a desktop platform without FCM) must not block
/// startup, so failures are logged and swallowed.
Future<void> _initFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (error, stack) {
    Logger('main').warning('Firebase init skipped: $error', error, stack);
  }
}

/// Background/terminated push entry point. The OS renders the `notification`
/// block itself, so there is nothing to do here yet — but a registered handler
/// is required for background delivery to work.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

class ChessApp extends ConsumerWidget {
  const ChessApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeData = ref.watch(themeDataProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.t.common.appTitle,
      locale: TranslationProvider.of(context).flutterLocale,
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
      theme: themeData,
      // The reality check lives here rather than on a route: it is an
      // interruption, not a destination, so it must not land in history.
      builder: (context, child) => RealityCheckHost(
        navigatorKey: rootNavigatorKey,
        child: _GlobalUiScale(child: child),
      ),
    );
  }
}

/// A baked-in UI zoom. The design is dense at native size, so scale the whole
/// view uniformly — text, icons, fixed pixel sizes and the board alike, exactly
/// like a browser zoom — without editing individual tokens. Tune [_factor].
class _GlobalUiScale extends StatelessWidget {
  const _GlobalUiScale({required this.child});

  /// 1.0 = native. The user reads the native layout as a touch small; ~1.2
  /// lands around a comfortable 120% browser-zoom.
  static const double _factor = 1.2;

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (child == null) {
      return const SizedBox.shrink();
    }

    final mq = MediaQuery.of(context);
    // Lay the app out in a logical space shrunk by [_factor], then scale that
    // space up to fill the real window — so every size grows by [_factor].
    final scaledSize = mq.size / _factor;

    return MediaQuery(
      data: mq.copyWith(
        size: scaledSize,
        padding: mq.padding * (1 / _factor),
        viewPadding: mq.viewPadding * (1 / _factor),
        viewInsets: mq.viewInsets * (1 / _factor),
      ),
      child: FittedBox(
        fit: .fill,
        child: SizedBox.fromSize(size: scaledSize, child: child),
      ),
    );
  }
}

class _EagerInitialization extends ConsumerWidget {
  const _EagerInitialization({required this._child});

  final Widget _child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(talkerProvider);
    ref.watch(currenciesProvider);
    ref.watch(accessTokenStateProvider);
    ref.watch(dioProvider);
    ref.watch(authorizedDioProvider);
    ref.watch(notificationsControllerProvider);
    ref.watch(pushMessagingProvider);
    ref.watch(runningGamesProvider);
    ref.watch(referralClaimProvider);
    // Asked once at startup so a session that BEGINS inside a maintenance
    // window sees the wall immediately, rather than after four requests fail.
    ref.watch(maintenanceStatusProvider);

    return _child;
  }
}

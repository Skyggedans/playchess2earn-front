/// The app's composition root, without the process around it.
///
/// `main()` owns the process: the zone guard, the binding, the client-error
/// hooks, the URL strategy, Firebase and `runApp`. Everything that decides what
/// the app IS — the root container's observers, retry and wiring, the eagerly
/// started providers, the widget tree — lives here, so a test that owns its
/// own binding and zone can build the very same app without calling `main()`.
///
/// ## Building the app from an end-to-end test
///
/// ```dart
/// final container = createAppContainer(
///   extraOverrides: [...e2eOverrides, ...],
/// );
///
/// await $.pumpWidget(buildApp(container));
/// ```
///
/// What `main()` does that the test must decide about:
///
/// * **Never call `main()`.** It runs `ensureInitialized` inside its own
///   `runZonedGuarded`; a Patrol / integration binding already exists in a
///   different zone, and `runApp` from the guard's zone trips the framework's
///   zone-mismatch check.
/// * **Pass [e2eOverrides] on a device run, or framework errors stop failing
///   the test.** The app eagerly starts `talkerProvider`, which takes
///   `FlutterError.onError` for itself. Under `flutter test` it now passes
///   each error on to the handler it replaced — the binding's — so a build
///   exception, an overflow or a failed assertion fails the test either way
///   (EG-623). A Patrol run on a device has no `FLUTTER_TEST` in its
///   environment and still needs [e2eOverrides], which swaps in the same
///   Talker without the takeover.
/// * **Firebase is not needed and may stay uninitialised.** Nothing but push
///   touches it: `pushMessagingProvider` (started eagerly below) bails out on
///   web before reaching Firebase unless the build defines `FCM_VAPID_KEY`
///   *and* `FCM_WEB_API_KEY` / `FCM_WEB_APP_ID` — so an e2e define file must
///   leave those out. Should one slip in, `FirebaseMessaging.instance` throws
///   `[core/no-app]` inside the provider's own `try` and is logged as a
///   warning; sign-in and play are untouched. No override is required.
/// * **The URL strategy is optional.** `initPlatformSpecifics()` only calls
///   `usePathUrlStrategy()` on web. Without it the engine keeps the default
///   hash strategy and the router reads its first location from the page's
///   fragment — an empty one is `/`, which redirects a signed-out visitor to
///   `/welcome`, exactly as in production. If a test does want path URLs it
///   must call it once per page load, before the first pump: a second call, or
///   one after the engine has created its browser history, fails a debug
///   assertion ("Cannot set URL strategy a second time or after the app has
///   been initialized").
/// * **The client-error hooks are optional.** `main()` reads
///   `clientErrorHooksProvider` before `runApp`; a test may skip it. A test
///   that reads it (with [e2eOverrides], and before the first pump, as
///   `main()` does) gets hooks that chain to whatever handler they found —
///   the binding's, so a framework error still fails the test — and that ship
///   WARNING+ log records to the backend's client-error endpoint, harmless
///   against a throwaway backend. Read WITHOUT [e2eOverrides] they chain to
///   Talker's handler instead, and the binding hears nothing. The binding
///   restores its own `FlutterError.onError` after the test either way.
/// * **Do not dispose the container**, just as `main()` never does: the root
///   observer's dispose log reads Talker from a container riverpod is already
///   tearing down, which riverpod refuses with a `StateError` per provider.
/// * **`Logger.root.level`** is `main()`'s; set it in the test if the app's
///   log lines are wanted in the runner's output.
/// * **Compile-time config** (`AppConfig`) comes from `--dart-define-from-file`
///   exactly as in a normal build; `FLAVOR` must be set (`dev`), because
///   `AppConfig.flavor` throws on anything else.
///
/// Extra overrides go after the app's own wiring and must not override any of
/// the providers the wiring already overrides (`maintenanceReporterProvider`,
/// `clientErrorSinkProvider`, `sessionGatewayProvider`,
/// `sessionAccessTokenProvider`, `currentUserProvider`,
/// `userRepositoryProvider`): a debug-mode [ProviderContainer] refuses a
/// provider overridden twice. Override what the wiring points AT instead —
/// `authControllerProvider`, `maintenanceSignalProvider` and so on. Nor may
/// they override `talkerProvider` a second time: [e2eOverrides] already does.
library;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/i18n/providers.dart';
import 'package:playchess2earn/src/core/network/api/content_type_interceptor.dart';
import 'package:playchess2earn/src/core/network/api/maintenance_interceptor.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/currencies.dart';
import 'package:playchess2earn/src/core/theme/providers/theme_data.dart';
import 'package:playchess2earn/src/core/utils/app_observer.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/diagnostics/integration/providers.dart';
import 'package:playchess2earn/src/features/maintenance/integration/providers.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/application/push_messaging_provider.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/responsible/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/application/providers.dart';
import 'package:playchess2earn/src/features/user/application/referral_claim_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/widgets.dart';

/// The root container: the app's observers, its retry rule and its wiring,
/// then [extraOverrides] after them.
ProviderContainer createAppContainer({
  List<Override> extraOverrides = const [],
}) {
  return ProviderContainer(
    observers: [AppObserver()],
    retry: appRetry,
    overrides: [..._overrides, ...extraOverrides],
  );
}

/// What a test that owns the binding passes to [createAppContainer], ahead of
/// its own overrides: the app's Talker without its takeover of
/// `FlutterError.onError`, so framework errors still reach the binding and
/// fail the test. `main()` never passes it.
final List<Override> e2eOverrides = [
  talkerProvider.overrideWith((ref) => createTalker()),
];

/// The whole app over [container], ready for `runApp` or `pumpWidget`.
Widget buildApp(ProviderContainer container) {
  return UncontrolledProviderScope(
    container: container,
    child: TranslationProvider(
      child: const _EagerInitialization(child: ChessApp()),
    ),
  );
}

/// The root container's retry rule.
///
/// Deterministic client errors (4xx) won't change on a repeat — retrying
/// them just masks the failure as a perpetual loading state (e.g. a game
/// opened with a non-existent id 404s, and the default backoff would spin
/// for ~10 attempts before settling). Skip retry for those so the error
/// surfaces at once; everything else keeps the default exponential backoff.
///
/// A declared outage is the same kind of pointless: the platform has said
/// it is down, the maintenance wall is already up saying so, and every
/// provider behind it would otherwise sit in an exponential backoff loop
/// hammering a server that has told us not to. Only the DECLARED case is
/// skipped — an ordinary 5xx still retries, because that is a hiccup and a
/// repeat may well work.
///
/// A page where JSON should be is pointless for the same reason: an
/// HTML-serving layer in front of the API path answers the same way however
/// often it is asked (EG-369), and the retry budget spent on it is precisely
/// the silent spinner the guard exists to remove.
@visibleForTesting
Duration? appRetry(int retryCount, Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;

    if (status != null && status >= 400 && status < 500) {
      return null;
    }

    if (isDeclaredMaintenanceError(error)) {
      return null;
    }

    if (isHtmlResponseError(error)) {
      return null;
    }
  }

  return ProviderContainer.defaultRetry(retryCount, error);
}

final _overrides = [
  // Wire the network layer's neutral outage contract to the maintenance
  // feature's notifier. Same shape as the session wiring below, and the
  // only place `core/network` and the maintenance feature meet.
  maintenanceReporterProvider.overrideWith(
    (ref) => ref.watch(maintenanceSignalProvider.notifier),
  ),
  // Wire the hooks' neutral sink to the diagnostics feature's reporter —
  // the same shape again, and the only place `core/diagnostics` and the
  // diagnostics feature meet.
  clientErrorSinkProvider.overrideWith(
    (ref) => ref.watch(clientErrorReporterProvider.notifier),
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
];

class ChessApp extends ConsumerWidget {
  const ChessApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeData = ref.watch(themeDataProvider);
    final router = ref.watch(routerProvider);
    // The player's language, not the translation's: a language whose files
    // have not landed reads English strings, but its direction, its Material
    // labels and its formats are already its own (EG-804).
    final language = ref.watch(appLanguageProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.t.common.appTitle,
      locale: language.locale,
      supportedLocales: AppLanguage.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
      theme: themeData,
      // The reality check lives here rather than on a route: it is an
      // interruption, not a destination, so it must not land in history.
      // The test-money ribbon (EG-852) sits above every route, so the
      // landing, the game page and each dialog are under it, and inside the
      // scale, so its text is the size of the rest.
      builder: (context, child) => RealityCheckHost(
        navigatorKey: rootNavigatorKey,
        child: GlobalUiScale(
          child: TestMoneyRibbon(child: child ?? const SizedBox.shrink()),
        ),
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
    // Decoded while signed in, so the "My games" popover does not fetch and
    // decode the piece set during its own open animation (EG-810).
    ref.watch(runningGamesBoardImagesProvider);
    ref.watch(referralClaimProvider);
    // Listened for the whole session, or riverpod pauses the grant's own
    // listener on the signed-in user and a sign-out leaves the camera,
    // microphone and screen of a held capture running.
    ref.watch(captureGrantProvider);
    // Asked once at startup so a session that BEGINS inside a maintenance
    // window sees the wall immediately, rather than after four requests fail.
    ref.watch(maintenanceStatusProvider);

    return _child;
  }
}

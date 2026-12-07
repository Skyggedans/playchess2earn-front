import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/bootstrap.dart';
import 'package:playchess2earn/firebase_options.dart';
import 'package:playchess2earn/src/app/router/routes.dart'
    show preloadDeferredPages;
import 'package:playchess2earn/src/core/config/startup_configuration.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_hooks.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/zone_guard.dart';
import 'package:playchess2earn/src/core/i18n/app_language_settings.dart';
import 'package:playchess2earn/src/core/telegram/telegram_bridge.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/telegram/telegram_bridge_web.dart';
import 'package:playchess2earn/src/core/utils/platform.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/utils/platform_web.dart';

void main() {
  ProviderContainer? container;

  // The whole of startup runs inside the guard, `ensureInitialized` included:
  // `runApp` has to share a zone with it, and on the web the zone is the only
  // thing that ever hears about an uncaught async error.
  runGuardedForClientErrors(() async {
    WidgetsFlutterBinding.ensureInitialized();
    Logger.root.level = Level.ALL;

    // Every date is formatted in the app's own locale rather than in intl's
    // ambient default (EG-634), and intl refuses a locale whose symbols it has
    // not loaded — it throws rather than falling back. The Material
    // localisation delegate loads them for the widget tree, but a date built
    // outside one, or before the first frame, would not be covered: the PGN
    // export's filename is built in a provider. Once here, for all of them.
    await initializeDateFormatting();

    // The language the first frame is drawn in: the one this device chose,
    // else the browser's or the device's own when the site is offered in it,
    // else English (EG-804). Before `runApp`, so nothing is drawn twice.
    await bootAppLanguage();

    // Before anything is built or asked for: a build that cannot reach a
    // backend says so instead of booting an app whose every screen would wait
    // forever on a server it was never given (EG-369).
    final fault = configurationFault(baseUrl: AppConfig.baseurl);

    if (fault != null) {
      Logger('main').severe(fault);
      runApp(ConfigurationErrorApp(fault: fault));

      return;
    }

    final scope = createAppContainer();

    container = scope;

    // Hooks go in before Firebase, so its init warning is the first thing
    // they hear, and before `runApp`, so no frame is built unwatched.
    scope.read(clientErrorHooksProvider);

    await initPlatformSpecifics();
    await _initFirebase();

    // The deferred page parts (EG-880): split files on the web, loaded when
    // their page opens; in an app binary they must still be loaded once.
    if (!kIsWeb) await preloadDeferredPages();

    runApp(buildApp(scope));

    // Inside the Telegram Mini App (EG-849): drop Telegram's placeholder and
    // open to the full height. A no-op anywhere else.
    signalTelegramReady();
  }, sink: () => container?.read(clientErrorSinkProvider));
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

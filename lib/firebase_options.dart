// Firebase app configuration.
//
// Android values are REAL (from android/app/google-services.json) and are
// committed: they are public client identifiers, not secrets.
//
// The Web config is supplied at BUILD time instead of being committed, so a
// deploy can point at a different Firebase project without a code change and
// nobody has to paste console values into a file that gets reviewed:
//
//   flutter build web \
//     --dart-define=FCM_WEB_API_KEY=... \
//     --dart-define=FCM_WEB_APP_ID=... \
//     --dart-define=FCM_WEB_MEASUREMENT_ID=... \
//     --dart-define=FCM_VAPID_KEY=...
//
// Web push additionally needs the VAPID key (see `PushMessaging`) and
// web/firebase-config.js, which the same values feed. Leave them unset and web
// push simply stays off — see `PushMessaging.isWebPushConfigured`.
//
// The iOS/macOS `apiKey`s are still placeholders; fill them from the console
// before shipping a mobile build.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for the current platform.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      TargetPlatform.macOS => macos,
      _ => throw UnsupportedError(
        'FirebaseOptions are not configured for $defaultTargetPlatform.',
      ),
    };
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAlh1dXz7pZ1W69dp-imXD2EPzkDNdSmtA',
    appId: '1:46428390551:android:8c650b3dabc205ee4955d2',
    messagingSenderId: '46428390551',
    projectId: 'playchess2earn-7c5da',
    storageBucket: 'playchess2earn-7c5da.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'REPLACE_WITH_IOS_API_KEY',
    appId: '1:46428390551:ios:71412656f381f8a84955d2',
    messagingSenderId: '46428390551',
    projectId: 'playchess2earn-7c5da',
    storageBucket: 'playchess2earn-7c5da.firebasestorage.app',
    iosBundleId: 'com.playchess2earn',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'REPLACE_WITH_MACOS_API_KEY',
    appId: '1:46428390551:ios:f6bc2c90bb07d4954955d2',
    messagingSenderId: '46428390551',
    projectId: 'playchess2earn-7c5da',
    storageBucket: 'playchess2earn-7c5da.firebasestorage.app',
    iosBundleId: 'com.playchess2earn',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: webApiKey,
    appId: webAppId,
    messagingSenderId: '46428390551',
    projectId: 'playchess2earn-7c5da',
    authDomain: 'playchess2earn-7c5da.firebaseapp.com',
    storageBucket: 'playchess2earn-7c5da.firebasestorage.app',
    measurementId: webMeasurementId,
  );

  /// Web app identifiers, injected at build time. Empty means "web push is not
  /// configured for this build", which every consumer treats as off rather
  /// than as a reason to fail.
  static const webApiKey = String.fromEnvironment('FCM_WEB_API_KEY');
  static const webAppId = String.fromEnvironment('FCM_WEB_APP_ID');
  static const webMeasurementId = String.fromEnvironment(
    'FCM_WEB_MEASUREMENT_ID',
  );

  /// Whether this build carries enough web config to talk to Firebase at all.
  static bool get isWebConfigured =>
      webApiKey.isNotEmpty && webAppId.isNotEmpty;
}

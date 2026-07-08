// PLACEHOLDER — regenerate with `flutterfire configure` (project
// playchess2earn-7c5da) to produce the authoritative file.
//
// Android values are REAL (from android/app/google-services.json). The iOS/macOS
// `apiKey` and the ENTIRE Web config are placeholders — fill them from the
// Firebase console (Project settings → your web app) before push works there.
// The Web target additionally needs a Web-Push VAPID key (see
// PushMessaging._webPushVapidKey) and web/firebase-messaging-sw.js.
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
    apiKey: 'REPLACE_WITH_WEB_API_KEY',
    appId: 'REPLACE_WITH_WEB_APP_ID',
    messagingSenderId: '46428390551',
    projectId: 'playchess2earn-7c5da',
    authDomain: 'playchess2earn-7c5da.firebaseapp.com',
    storageBucket: 'playchess2earn-7c5da.firebasestorage.app',
    measurementId: 'REPLACE_WITH_WEB_MEASUREMENT_ID',
  );
}

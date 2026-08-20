// Firebase web config for the FCM service worker.
//
// A service worker cannot read `--dart-define`, so the same values that reach
// Dart through those defines have to reach the worker through a file. Copy this
// to web/firebase-config.js at build/deploy time with the real values from the
// Firebase console (Project settings → your web app).
//
// The real firebase-config.js is gitignored: not because these are secrets —
// they are public client identifiers — but so a deploy can point at a different
// Firebase project without editing a tracked file.
//
// Leave it absent and the worker skips initialisation; web push stays off, the
// rest of the app is unaffected. `PushMessaging.isWebPushConfigured` makes the
// Dart side agree.
self.firebaseConfig = {
  apiKey: 'REPLACE_WITH_WEB_API_KEY',
  appId: 'REPLACE_WITH_WEB_APP_ID',
  messagingSenderId: '46428390551',
  projectId: 'playchess2earn-7c5da',
  authDomain: 'playchess2earn-7c5da.firebaseapp.com',
  storageBucket: 'playchess2earn-7c5da.firebasestorage.app',
  measurementId: 'REPLACE_WITH_WEB_MEASUREMENT_ID',
};

// FCM web service worker. firebase_messaging (web) auto-registers this file at
// /firebase-messaging-sw.js to receive background/data messages in the browser.
//
// The config lives in firebase-config.js, written at build/deploy time from the
// same values that reach Dart via --dart-define (see firebase-config.example.js
// and lib/firebase_options.dart). A worker has no access to --dart-define, so
// this is how the two halves stay in agreement.
importScripts('https://www.gstatic.com/firebasejs/10.12.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.12.0/firebase-messaging-compat.js');

// Absent on a build with no web-push config. Failing here would leave a broken
// worker registered for the origin, so the worker simply does nothing instead —
// which is what the Dart side already assumes when the VAPID key is empty.
try {
  importScripts('firebase-config.js');
} catch (error) {
  console.info('firebase-config.js missing; web push is disabled.', error);
}

if (self.firebaseConfig && self.firebaseConfig.apiKey) {
  firebase.initializeApp(self.firebaseConfig);

  // Enables background message handling; the browser renders the notification.
  firebase.messaging();
}

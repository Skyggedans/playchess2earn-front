// FCM web service worker. firebase_messaging (web) auto-registers this file at
// /firebase-messaging-sw.js to receive background/data messages in the browser.
//
// PLACEHOLDER: fill apiKey/appId/measurementId with the Firebase web-app config
// from the console (or run `flutterfire configure`), matching lib/firebase_options.dart.
importScripts('https://www.gstatic.com/firebasejs/10.12.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.12.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'REPLACE_WITH_WEB_API_KEY',
  appId: 'REPLACE_WITH_WEB_APP_ID',
  messagingSenderId: '46428390551',
  projectId: 'playchess2earn-7c5da',
  authDomain: 'playchess2earn-7c5da.firebaseapp.com',
  storageBucket: 'playchess2earn-7c5da.firebasestorage.app',
  measurementId: 'REPLACE_WITH_WEB_MEASUREMENT_ID',
});

// Enables background message handling; the browser renders the notification.
firebase.messaging();

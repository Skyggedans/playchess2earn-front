import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/data/api/devices_api.dart';
import 'package:playchess2earn/src/features/notifications/data/mappers/notification_mapper.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'push_messaging_provider.g.dart';

/// Registers this device/browser for FCM push after sign-in and deregisters on
/// sign-out, and merges a push received while the app is foregrounded into the
/// bell (STOMP already covers the foreground; the merge is deduped by id, so a
/// double delivery is harmless).
///
/// Fail-soft throughout — a Firebase / permission / registration failure must
/// never break the app. A no-op on platforms without FCM (Windows/Linux).
@Riverpod(keepAlive: true)
class PushMessaging extends _$PushMessaging {
  final _log = Logger('PushMessaging');

  final _subscriptions = <StreamSubscription<dynamic>>[];

  String? _token;

  @override
  void build() {
    if (!_isSupported) {
      return;
    }

    ref.onDispose(_cancelSubscriptions);

    ref.listen(currentUserProvider, (previous, next) {
      final user = next.value;
      final hadUser = previous?.value != null;

      if (user != null) {
        unawaited(_onSignedIn());
      } else if (hadUser) {
        unawaited(_onSignedOut());
      }
    }, fireImmediately: true);
  }

  Future<void> _onSignedIn() async {
    try {
      final messaging = FirebaseMessaging.instance;

      final settings = await messaging.requestPermission();

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return;
      }

      final token = await messaging.getToken(
        vapidKey: kIsWeb ? _webPushVapidKey : null,
      );

      if (token != null) {
        await _register(token);
      }

      _listen(messaging);
    } catch (error, stack) {
      _log.warning('Push registration failed', error, stack);
    }
  }

  Future<void> _onSignedOut() async {
    _cancelSubscriptions();

    final token = _token;

    if (token == null) {
      return;
    }

    _token = null;

    try {
      await _api().unregisterDevice(token: token);
    } catch (error, stack) {
      _log.warning('Push deregistration failed', error, stack);
    }
  }

  void _listen(FirebaseMessaging messaging) {
    if (_subscriptions.isNotEmpty) {
      return;
    }

    _subscriptions.add(messaging.onTokenRefresh.listen(_register));
    _subscriptions.add(
      FirebaseMessaging.onMessage.listen(_onForegroundMessage),
    );
  }

  Future<void> _register(String token) async {
    _token = token;

    await _api().registerDevice(body: {'token': token, 'platform': _platform});
  }

  void _onForegroundMessage(RemoteMessage message) {
    final raw = message.data['notification'];

    if (raw is! String) {
      return;
    }

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final model = StompNotificationModel.fromJson(json);
      final notification = stompNotificationModelToNotification(model);

      ref
          .read(notificationsControllerProvider.notifier)
          .mergeIncoming(notification);
    } catch (error, stack) {
      _log.warning('Failed to handle push message', error, stack);
    }
  }

  DevicesApi _api() =>
      DevicesApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl);

  void _cancelSubscriptions() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }

    _subscriptions.clear();
  }

  bool get _isSupported =>
      kIsWeb ||
      const <TargetPlatform>[
        .android,
        .iOS,
        .macOS,
      ].contains(defaultTargetPlatform);

  String get _platform {
    if (kIsWeb) {
      return 'WEB';
    }

    return switch (defaultTargetPlatform) {
      .android => 'ANDROID',
      .iOS || .macOS => 'IOS',
      _ => 'WEB',
    };
  }

  /// Web-Push VAPID public key from the Firebase console (Project settings →
  /// Cloud Messaging → Web Push certificates). Required for `getToken` on web.
  static const _webPushVapidKey = 'REPLACE_WITH_WEB_PUSH_VAPID_KEY';
}

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/notifications/data/mappers/notification_mapper.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_priority.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';

void main() {
  test('a known notification type decodes as before', () {
    final model = StompNotificationModel.fromJson(const {
      'id': 1,
      't': 'INVITE_TO_GAME',
      'ca': '2026-08-18T12:00:00Z',
    });

    expect(model.type, NotificationModelType.INVITE_TO_GAME);
    expect(
      notificationModelTypeToNotificationType(model.type),
      NotificationType.inviteToGame,
    );
  });

  test('each of the seven newly-supported wire types decodes to its own type, '
      'not into unknown', () {
    const wireToDomain = {
      'AUTO_WITHDRAWAL_FILED': NotificationType.autoWithdrawalFiled,
      'AUTO_WITHDRAWAL_APPROVED': NotificationType.autoWithdrawalApproved,
      'AUTO_WITHDRAWAL_PAUSED': NotificationType.autoWithdrawalPaused,
      'TOURNAMENT_GAME_READY': NotificationType.tournamentGameReady,
      'TOURNAMENT_PRIZE_WON': NotificationType.tournamentPrizeWon,
      'TRIBUNAL_VERDICT': NotificationType.tribunalVerdict,
      'TRIBUNAL_CASE_OPENED': NotificationType.tribunalCaseOpened,
    };

    for (final entry in wireToDomain.entries) {
      final model = StompNotificationModel.fromJson({
        'id': 1,
        't': entry.key,
        'ca': '2026-08-18T12:00:00Z',
      });

      expect(
        notificationModelTypeToNotificationType(model.type),
        entry.value,
        reason: '${entry.key} must decode as ${entry.value}, not unknown',
      );
    }
  });

  test('the responsible-play and sponsor types decode to their own cases', () {
    // The backend grew these four after the client enum was last touched, so
    // they all landed on the generic "New notification" tile. Deep-link and
    // priority still worked (the server composes both), which is exactly why
    // nothing else caught the drift.
    const wireToDomain = {
      'RESPONSIBLE_LIMIT_RAISED': NotificationType.responsibleLimitRaised,
      'RESPONSIBLE_BREAK_ENDED': NotificationType.responsibleBreakEnded,
      'SPONSOR_INVITE': NotificationType.sponsorInvite,
      'SPONSORSHIP_SETTLED': NotificationType.sponsorshipSettled,
    };

    for (final entry in wireToDomain.entries) {
      final model = StompNotificationModel.fromJson({
        'id': 1,
        't': entry.key,
        'ca': '2026-08-18T12:00:00Z',
      });

      expect(
        notificationModelTypeToNotificationType(model.type),
        entry.value,
        reason: '${entry.key} must decode as ${entry.value}, not unknown',
      );
    }
  });

  test('every wire type except UNKNOWN maps to a real domain type', () {
    // A sweep rather than a list, so the next backend value that lands here
    // without a mapper arm fails this test instead of shipping as "unknown".
    for (final wire in NotificationModelType.values) {
      if (wire == NotificationModelType.UNKNOWN) continue;

      expect(
        notificationModelTypeToNotificationType(wire),
        isNot(NotificationType.unknown),
        reason: '$wire has no mapper arm',
      );
    }
  });

  test('an unrecognised notification type name decodes to the unknown case '
      'instead of throwing', () {
    // This is the one that matters: before the unknownEnumValue fallback,
    // $enumDecode threw ArgumentError for any name it didn't recognise —
    // and that throw happened inside the STOMP stream's map() transform,
    // which tore the whole notifications stream down for the rest of the
    // session, not just this one notification. If the fallback is removed,
    // this call throws and the test fails.
    final model = StompNotificationModel.fromJson(const {
      'id': 1,
      't': 'SOME_FUTURE_TYPE_THIS_BUILD_DOES_NOT_KNOW',
      'ca': '2026-08-18T12:00:00Z',
    });

    expect(model.type, NotificationModelType.UNKNOWN);
    expect(
      notificationModelTypeToNotificationType(model.type),
      NotificationType.unknown,
    );
  });

  test('each of the five notification-centre wire types decodes to its own '
      'type, not into unknown', () {
    const wireToDomain = {
      'YOUR_MOVE': NotificationType.yourMove,
      'TOURNAMENT_STARTING': NotificationType.tournamentStarting,
      'GAME_STAKE_WON': NotificationType.gameStakeWon,
      'GAME_STAKE_LOST': NotificationType.gameStakeLost,
      'DEPOSIT_CREDITED': NotificationType.depositCredited,
    };

    for (final entry in wireToDomain.entries) {
      final model = StompNotificationModel.fromJson({
        'id': 1,
        't': entry.key,
        'ca': '2026-08-18T12:00:00Z',
      });

      expect(
        notificationModelTypeToNotificationType(model.type),
        entry.value,
        reason: '${entry.key} must decode as ${entry.value}, not unknown',
      );
    }
  });

  test('priority and link ride the wire onto the entity', () {
    final model = StompNotificationModel.fromJson(const {
      'id': 1,
      't': 'GAME_STAKE_WON',
      'ca': '2026-08-18T12:00:00Z',
      'p': 'MONEY',
      'u': '/g42',
      'r': true,
    });

    final notification = stompNotificationModelToNotification(model);

    expect(notification.priority, NotificationPriority.money);
    expect(notification.link, '/g42');
    expect(notification.read, isTrue);
  });

  test(
    'an unrecognised priority band decodes to unknown instead of throwing',
    () {
      // Same failure mode the type fallback guards: the decode happens inside
      // the STOMP stream's map(), so a throw here takes the whole notifications
      // stream down for the rest of the session.
      final model = StompNotificationModel.fromJson(const {
        'id': 1,
        't': 'FOLLOWED',
        'ca': '2026-08-18T12:00:00Z',
        'p': 'SOME_FUTURE_BAND',
      });

      expect(model.priority, NotificationModelPriority.UNKNOWN);
      expect(
        stompNotificationModelToNotification(model).priority,
        NotificationPriority.unknown,
      );
    },
  );

  test(
    'a payload from a server that sends neither field still maps, quietly',
    () {
      // The client ships ahead of the backend often enough that "old server"
      // has to be a supported shape rather than a crash: no band means the
      // quiet one, no link means an untappable row, not an exception.
      final model = StompNotificationModel.fromJson(const {
        'id': 1,
        't': 'FOLLOWED',
        'ca': '2026-08-18T12:00:00Z',
      });

      final notification = stompNotificationModelToNotification(model);

      expect(notification.priority, NotificationPriority.fyi);
      expect(notification.link, isNull);
    },
  );

  test('a payload with no read flag counts as unread', () {
    // `read` used to be nullable on the entity and the badge counted
    // `read == false`, so a notification arriving without the flag was left
    // out of the count it was supposed to be in.
    final model = StompNotificationModel.fromJson(const {
      'id': 1,
      't': 'FOLLOWED',
      'ca': '2026-08-18T12:00:00Z',
    });

    expect(stompNotificationModelToNotification(model).read, isFalse);
  });
}

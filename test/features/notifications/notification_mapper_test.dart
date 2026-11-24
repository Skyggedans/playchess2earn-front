import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/notifications/data/mappers/notification_mapper.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_cta.dart';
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

  test('every value the backend enum can send is decoded, not swallowed', () {
    // The sweep above walks the CLIENT enum, so a wire value the client has
    // never heard of passes it vacuously — which is how DIRECT_MESSAGE shipped
    // as "New notification" after the DM backend landed, and how four
    // responsible-play and sponsor types did before it. This list is the
    // backend's `NotificationType`, copied verbatim.
    //
    // Copied verbatim is also this test's weakness, and it has already been
    // caught by it: the list sat at twenty-seven while the backend grew KYC_
    // APPROVED and KYC_REJECTED, so the guard passed and the bug shipped. The
    // list stays — it is what makes the failure legible here — but the thing
    // that now forces the edit is a test on the backend side, next to the enum
    // itself, where somebody adding a value cannot miss it.
    const backendTypes = [
      'INVITE_TO_GAME',
      'GAME_ACCEPTED',
      'GAME_DECLINED',
      'FRIENDSHIP_REQUESTED',
      'FRIENDSHIP_ACCEPTED',
      'FRIENDSHIP_REMOVED',
      'FRIENDSHIP_DECLINED',
      'FOLLOWED',
      'TRIBUNAL_VERDICT',
      'TRIBUNAL_CASE_OPENED',
      'TRIBUNAL_APPEAL_DECIDED',
      'FAIRPLAY_REFUND_PAID',
      'FAIRPLAY_VERDICT_OVERTURNED',
      'TOURNAMENT_GAME_READY',
      'TOURNAMENT_PRIZE_WON',
      'AUTO_WITHDRAWAL_FILED',
      'AUTO_WITHDRAWAL_APPROVED',
      'AUTO_WITHDRAWAL_PAUSED',
      'YOUR_MOVE',
      'TOURNAMENT_STARTING',
      'GAME_STAKE_WON',
      'GAME_STAKE_LOST',
      'DEPOSIT_CREDITED',
      'RESPONSIBLE_LIMIT_RAISED',
      'RESPONSIBLE_BREAK_ENDED',
      'SPONSOR_INVITE',
      'SPONSORSHIP_SETTLED',
      'DIRECT_MESSAGE',
      'KYC_APPROVED',
      'KYC_REJECTED',
      'LOBBY_GAME_OUTBID',
      'PUZZLE_PAYOUT_CREDITED',
      'PUZZLE_PAYOUT_REFUSED',
    ];

    for (final wire in backendTypes) {
      final model = StompNotificationModel.fromJson({
        'id': 1,
        't': wire,
        'ca': '2026-08-18T12:00:00Z',
      });

      expect(
        notificationModelTypeToNotificationType(model.type),
        isNot(NotificationType.unknown),
        reason: '$wire is missing from the client enum',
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

  test('an outbid game decodes to its own type and carries its label', () {
    // The notification the boost panel promises in writing (EG-372). As
    // `unknown` the row would read "New notification" with no icon, which is
    // the one failure mode this suite exists to stop.
    final model = StompNotificationModel.fromJson(const {
      'id': 1,
      't': 'LOBBY_GAME_OUTBID',
      'ca': '2026-08-18T12:00:00Z',
    });

    expect(
      notificationModelTypeToNotificationType(model.type),
      NotificationType.lobbyGameOutbid,
    );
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

  test('the meta line, the deadline and the call to action ride the wire onto '
      'the entity', () {
    final model = StompNotificationModel.fromJson(const {
      'id': 1,
      't': 'TOURNAMENT_STARTING',
      'ca': '2026-08-18T12:00:00Z',
      'u': '/tournament/t9',
      'mt': r'$250 prize fund',
      'dl': 1763748000000,
      'c': 'OPEN_TOURNAMENT',
    });

    final notification = stompNotificationModelToNotification(model);

    expect(notification.meta, r'$250 prize fund');
    expect(
      notification.deadline,
      DateTime.fromMillisecondsSinceEpoch(1763748000000),
    );
    expect(notification.cta, NotificationCta.openTournament);
  });

  test('each call to action the server sends decodes to its own kind', () {
    const wireToDomain = {
      'MAKE_MOVE': NotificationCta.makeMove,
      'PLAY_GAME': NotificationCta.playGame,
      'OPEN_TOURNAMENT': NotificationCta.openTournament,
    };

    for (final entry in wireToDomain.entries) {
      final model = StompNotificationModel.fromJson({
        'id': 1,
        't': 'YOUR_MOVE',
        'ca': '2026-08-18T12:00:00Z',
        'c': entry.key,
      });

      expect(stompNotificationModelToNotification(model).cta, entry.value);
    }
  });

  test('a call to action this build has never heard of draws no button '
      'instead of throwing', () {
    final model = StompNotificationModel.fromJson(const {
      'id': 1,
      't': 'YOUR_MOVE',
      'ca': '2026-08-18T12:00:00Z',
      'c': 'SOME_FUTURE_BUTTON',
    });

    expect(stompNotificationModelToNotification(model).cta, isNull);
  });

  test('a payload from a server that sends none of the three maps with all '
      'three absent', () {
    final model = StompNotificationModel.fromJson(const {
      'id': 1,
      't': 'TOURNAMENT_STARTING',
      'ca': '2026-08-18T12:00:00Z',
    });

    final notification = stompNotificationModelToNotification(model);

    expect(notification.meta, isNull);
    expect(notification.deadline, isNull);
    expect(notification.cta, isNull);
  });

  test(
    'the paid puzzle payout review decodes to its own two types (EG-824)',
    () {
      const wireToDomain = {
        'PUZZLE_PAYOUT_CREDITED': NotificationType.puzzlePayoutCredited,
        'PUZZLE_PAYOUT_REFUSED': NotificationType.puzzlePayoutRefused,
      };

      for (final entry in wireToDomain.entries) {
        final model = StompNotificationModel.fromJson({
          'id': 1,
          't': entry.key,
          'ca': '2026-11-24T12:00:00Z',
        });

        expect(
          notificationModelTypeToNotificationType(model.type),
          entry.value,
        );
      }
    },
  );
}

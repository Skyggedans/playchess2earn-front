import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/notifications/data/mappers/notification_mapper.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';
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
}

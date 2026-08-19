import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/integration/game_adapter.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/user_adapter.dart';

import 'notification_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<StompNotificationModel, Notification>(),
], converters: _notificationConverters)
class NotificationMapper extends $NotificationMapper {}

Notification stompNotificationModelToNotification(
  StompNotificationModel source,
) => NotificationMapper().convert<StompNotificationModel, Notification>(source);

const _notificationConverters = [
  ...coreConverters,
  TypeConverter<StompGameModel, Game>(decodeRealtimeGame),
  TypeConverter<StompUserModel, User>(decodeRealtimeUser),
  TypeConverter<NotificationModelType, NotificationType>(
    notificationModelTypeToNotificationType,
  ),
];

NotificationType notificationModelTypeToNotificationType(
  NotificationModelType source,
) => switch (source) {
  .INVITE_TO_GAME => .inviteToGame,
  .GAME_ACCEPTED => .gameAccepted,
  .GAME_DECLINED => .gameDeclined,
  .FRIENDSHIP_REQUESTED => .friendshipRequested,
  .FRIENDSHIP_ACCEPTED => .friendshipAccepted,
  .FRIENDSHIP_REMOVED => .friendshipRemoved,
  .FRIENDSHIP_DECLINED => .friendshipDeclined,
  .FOLLOWED => .followed,
  .TRIBUNAL_VERDICT => .tribunalVerdict,
  .TRIBUNAL_CASE_OPENED => .tribunalCaseOpened,
  .TOURNAMENT_GAME_READY => .tournamentGameReady,
  .TOURNAMENT_PRIZE_WON => .tournamentPrizeWon,
  .AUTO_WITHDRAWAL_FILED => .autoWithdrawalFiled,
  .AUTO_WITHDRAWAL_APPROVED => .autoWithdrawalApproved,
  .AUTO_WITHDRAWAL_PAUSED => .autoWithdrawalPaused,
  .UNKNOWN => .unknown,
};

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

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
  TypeConverter<StompGameModel, Game>(stompGameModelToGame),
  TypeConverter<StompUserModel, User>(stompUserModelToUser),
  TypeConverter<NotificationModelType, NotificationType>(
    notificationModelTypeToNotificationType,
  ),
];

NotificationType notificationModelTypeToNotificationType(
  NotificationModelType source,
) => switch (source) {
  .INVITE_TO_GAME => .inviteToGame,
  .GAME_ACCEPTED => .gameAccepted,
};

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

part 'notification.freezed.dart';

@Freezed(toJson: false, fromJson: false)
abstract class Notification with _$Notification {
  const factory Notification({
    required int id,
    required NotificationType type,
    required DateTime createdAt,
    String? message,
    User? fromUser,
    User? toUser,
    Game? lobbyGame,
    bool? read,
  }) = _Notification;
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';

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

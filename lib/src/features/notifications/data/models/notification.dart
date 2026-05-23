// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/data/mappers/notification_mapper.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

part 'notification.freezed.dart';
part 'notification.g.dart';

StompNotificationModel deserializeStompNotificationModel(
  Map<String, dynamic> json,
) => StompNotificationModel.fromJson(json);

enum NotificationModelType { INVITE_TO_GAME, GAME_ACCEPTED }

@Freezed(copyWith: false, equal: false)
abstract class StompNotificationModel with _$StompNotificationModel {
  const factory StompNotificationModel({
    required int id,
    @JsonKey(name: 't') required NotificationModelType type,
    @JsonKey(name: 'ca') required String createdAt,
    @JsonKey(name: 'm') String? message,
    @JsonKey(name: 'l') StompGameModel? lobbyGame,
    @JsonKey(name: 'fu') StompUserModel? fromUser,
    @JsonKey(name: 'tu') StompUserModel? toUser,
    @JsonKey(name: 'r') bool? read,
  }) = _StompNotificationModel;

  const StompNotificationModel._();

  factory StompNotificationModel.fromEntity(Notification entity) =>
      NotificationMapper().convert(entity);

  factory StompNotificationModel.fromJson(Map<String, dynamic> json) =>
      _$StompNotificationModelFromJson(json);

  Notification toEntity() => NotificationMapper().convert(this);
}

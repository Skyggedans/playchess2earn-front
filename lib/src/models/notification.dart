// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/models/notification.auto_mappr.dart';

part 'notification.freezed.dart';
part 'notification.g.dart';

StompNotificationModel deserializeStompNotificationModel(
        Map<String, dynamic> json) =>
    StompNotificationModel.fromJson(json);

enum NotificationModelType {
  INVITE_TO_GAME,
  GAME_ACCEPTED,
}

@Freezed(
  copyWith: false,
  equal: false,
)
class StompNotificationModel with _$StompNotificationModel {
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

@AutoMappr(
  [
    MapType<StompNotificationModel, Notification>(),
  ],
  converters: converters,
)
class NotificationMapper extends $NotificationMapper {}

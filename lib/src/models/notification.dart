// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/models/notification.auto_mappr.dart';

part 'notification.freezed.dart';
part 'notification.g.dart';

NotificationModel deserializeNotificationModel(Map<String, dynamic> json) =>
    NotificationModel.fromJson(json);

enum NotificationModelType {
  INVITE_TO_GAME,
  GAME_ACCEPTED,
}

@Freezed(
  copyWith: false,
  equal: false,
)
class NotificationModel with _$NotificationModel {
  const factory NotificationModel({
    required int id,
    @JsonKey(name: 't') required NotificationModelType type,
    @JsonKey(name: 'ca') required String createdAt,
    @JsonKey(name: 'm') String? message,
    @JsonKey(name: 'l') GameModel? lobbyGame,
    @JsonKey(name: 'fu') UserModel? fromUser,
    @JsonKey(name: 'tu') UserModel? toUser,
    @JsonKey(name: 'r') bool? read,
  }) = _NotificationModel;

  const NotificationModel._();

  factory NotificationModel.fromEntity(Notification entity) =>
      NotificationMapper().convert(entity);

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      _$NotificationModelFromJson(json);

  Notification toEntity() => NotificationMapper().convert(this);
}

@AutoMappr(
  [
    MapType<NotificationModel, Notification>(),
  ],
  converters: converters,
)
class NotificationMapper extends $NotificationMapper {}

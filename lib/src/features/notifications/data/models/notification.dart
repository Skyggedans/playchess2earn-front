// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

part 'notification.freezed.dart';
part 'notification.g.dart';

StompNotificationModel deserializeStompNotificationModel(
  Map<String, dynamic> json,
) => StompNotificationModel.fromJson(json);

enum NotificationModelType {
  INVITE_TO_GAME,
  GAME_ACCEPTED,
  GAME_DECLINED,
  FRIENDSHIP_REQUESTED,
  FRIENDSHIP_ACCEPTED,
  FRIENDSHIP_REMOVED,
  FRIENDSHIP_DECLINED,
  FOLLOWED,
}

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

  factory StompNotificationModel.fromJson(Map<String, dynamic> json) =>
      _$StompNotificationModelFromJson(json);
}

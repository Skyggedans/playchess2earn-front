// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

part 'notification.freezed.dart';
part 'notification.g.dart';

StompNotificationModel deserializeStompNotificationModel(
  Map<String, dynamic> json,
) => StompNotificationModel.fromJson(json);

/// Mirrors the backend `NotificationType`.
///
/// [UNKNOWN] is client-only: the backend enum grows independently of app
/// releases, so an unrecognised wire value decodes here instead of throwing
/// and taking the whole realtime notifications stream down for an
/// already-shipped client.
enum NotificationModelType {
  INVITE_TO_GAME,
  GAME_ACCEPTED,
  GAME_DECLINED,
  FRIENDSHIP_REQUESTED,
  FRIENDSHIP_ACCEPTED,
  FRIENDSHIP_REMOVED,
  FRIENDSHIP_DECLINED,
  FOLLOWED,
  TRIBUNAL_VERDICT,
  TRIBUNAL_CASE_OPENED,
  TOURNAMENT_GAME_READY,
  TOURNAMENT_PRIZE_WON,
  AUTO_WITHDRAWAL_FILED,
  AUTO_WITHDRAWAL_APPROVED,
  AUTO_WITHDRAWAL_PAUSED,
  UNKNOWN,
}

@Freezed(copyWith: false, equal: false)
abstract class StompNotificationModel with _$StompNotificationModel {
  const factory StompNotificationModel({
    required int id,
    @JsonKey(name: 't', unknownEnumValue: NotificationModelType.UNKNOWN)
    required NotificationModelType type,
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

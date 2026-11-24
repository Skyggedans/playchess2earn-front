// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/core/network/pagination/pagination.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

part 'notification.freezed.dart';
part 'notification.g.dart';

StompNotificationModel deserializeStompNotificationModel(
  Map<String, dynamic> json,
) => StompNotificationModel.fromJson(json);

NotificationsResponse deserializeNotificationsResponse(
  Map<String, dynamic> json,
) => NotificationsResponse.fromJson(json);

UnreadCountModel deserializeUnreadCountModel(Map<String, dynamic> json) =>
    UnreadCountModel.fromJson(json);

/// Mirrors the backend `NotificationPriority`.
///
/// [UNKNOWN] is client-only for the same reason [NotificationModelType.UNKNOWN]
/// is: the bands are the server's to decide, and an unrecognised one must not
/// throw inside the STOMP `map()`.
enum NotificationModelPriority { ACT_NOW, MONEY, FYI, UNKNOWN }

/// Mirrors the backend `NotificationCta`.
///
/// [UNKNOWN] is client-only, for the reason [NotificationModelType.UNKNOWN] is:
/// a button the server grows after this build shipped must decode — to no
/// button — rather than throw inside the STOMP `map()`.
enum NotificationModelCta { MAKE_MOVE, PLAY_GAME, OPEN_TOURNAMENT, UNKNOWN }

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
  TRIBUNAL_APPEAL_DECIDED,
  FAIRPLAY_REFUND_PAID,
  FAIRPLAY_VERDICT_OVERTURNED,
  TOURNAMENT_GAME_READY,
  TOURNAMENT_PRIZE_WON,
  AUTO_WITHDRAWAL_FILED,
  AUTO_WITHDRAWAL_APPROVED,
  AUTO_WITHDRAWAL_PAUSED,
  YOUR_MOVE,
  TOURNAMENT_STARTING,
  GAME_STAKE_WON,
  GAME_STAKE_LOST,
  DEPOSIT_CREDITED,
  RESPONSIBLE_LIMIT_RAISED,
  RESPONSIBLE_BREAK_ENDED,
  SPONSOR_INVITE,
  SPONSORSHIP_SETTLED,
  DIRECT_MESSAGE,
  KYC_APPROVED,
  KYC_REJECTED,
  LOBBY_GAME_OUTBID,
  PUZZLE_PAYOUT_CREDITED,
  PUZZLE_PAYOUT_REFUSED,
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
    @JsonKey(name: 'r') @Default(false) bool read,
    @JsonKey(name: 'p', unknownEnumValue: NotificationModelPriority.UNKNOWN)
    NotificationModelPriority? priority,
    @JsonKey(name: 'u') String? link,
    @JsonKey(name: 'mt') String? meta,

    /// Epoch milliseconds.
    @JsonKey(name: 'dl') int? deadline,
    @JsonKey(name: 'c', unknownEnumValue: NotificationModelCta.UNKNOWN)
    NotificationModelCta? cta,
  }) = _StompNotificationModel;

  factory StompNotificationModel.fromJson(Map<String, dynamic> json) =>
      _$StompNotificationModelFromJson(json);
}

/// A page of the inbox feed — the `page` envelope the backend
/// `NotificationFeedDto` wraps its [PageModel] in, matching `PlayersResponse`.
@Freezed(copyWith: false, equal: false, fromJson: true, toJson: false)
abstract class NotificationsResponse with _$NotificationsResponse {
  const factory NotificationsResponse({
    required PageModel<StompNotificationModel> page,
  }) = _NotificationsResponse;

  factory NotificationsResponse.fromJson(Map<String, dynamic> json) =>
      _$NotificationsResponseFromJson(json);
}

/// The bell badge count — the backend `UnreadCountDto`.
@Freezed(copyWith: false, equal: false)
abstract class UnreadCountModel with _$UnreadCountModel {
  const factory UnreadCountModel({required int count}) = _UnreadCountModel;

  factory UnreadCountModel.fromJson(Map<String, dynamic> json) =>
      _$UnreadCountModelFromJson(json);
}

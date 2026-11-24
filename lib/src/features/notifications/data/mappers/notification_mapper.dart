import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/integration/game_adapter.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_cta.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_priority.dart';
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
  TypeConverter<NotificationModelPriority?, NotificationPriority>(
    notificationModelPriorityToNotificationPriority,
  ),
  TypeConverter<NotificationModelCta?, NotificationCta?>(
    notificationModelCtaToNotificationCta,
  ),
  TypeConverter<int?, DateTime?>(epochMillisToDateTime),
];

/// No kind and an unrecognised kind both mean no button: a guessed one would
/// be a promise the tap might not keep.
NotificationCta? notificationModelCtaToNotificationCta(
  NotificationModelCta? source,
) => switch (source) {
  .MAKE_MOVE => .makeMove,
  .PLAY_GAME => .playGame,
  .OPEN_TOURNAMENT => .openTournament,
  .UNKNOWN || null => null,
};

/// The deadline rides the wire as epoch milliseconds.
DateTime? epochMillisToDateTime(int? source) =>
    source == null ? null : DateTime.fromMillisecondsSinceEpoch(source);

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
  .TRIBUNAL_APPEAL_DECIDED => .tribunalAppealDecided,
  .FAIRPLAY_REFUND_PAID => .fairPlayRefundPaid,
  .FAIRPLAY_VERDICT_OVERTURNED => .fairPlayVerdictOverturned,
  .TOURNAMENT_GAME_READY => .tournamentGameReady,
  .TOURNAMENT_PRIZE_WON => .tournamentPrizeWon,
  .AUTO_WITHDRAWAL_FILED => .autoWithdrawalFiled,
  .AUTO_WITHDRAWAL_APPROVED => .autoWithdrawalApproved,
  .AUTO_WITHDRAWAL_PAUSED => .autoWithdrawalPaused,
  .YOUR_MOVE => .yourMove,
  .TOURNAMENT_STARTING => .tournamentStarting,
  .GAME_STAKE_WON => .gameStakeWon,
  .GAME_STAKE_LOST => .gameStakeLost,
  .DEPOSIT_CREDITED => .depositCredited,
  .RESPONSIBLE_LIMIT_RAISED => .responsibleLimitRaised,
  .RESPONSIBLE_BREAK_ENDED => .responsibleBreakEnded,
  .SPONSOR_INVITE => .sponsorInvite,
  .SPONSORSHIP_SETTLED => .sponsorshipSettled,
  .DIRECT_MESSAGE => .directMessage,
  .KYC_APPROVED => .kycApproved,
  .KYC_REJECTED => .kycRejected,
  .LOBBY_GAME_OUTBID => .lobbyGameOutbid,
  .PUZZLE_PAYOUT_CREDITED => .puzzlePayoutCredited,
  .PUZZLE_PAYOUT_REFUSED => .puzzlePayoutRefused,
  .UNKNOWN => .unknown,
};

/// A wire band the server did not send at all decodes to [fyi], not [unknown]:
/// a missing field means an older server, and the quiet band is the safe
/// reading of "no opinion". [unknown] is reserved for a band this build has
/// genuinely never heard of.
NotificationPriority notificationModelPriorityToNotificationPriority(
  NotificationModelPriority? source,
) => switch (source) {
  .ACT_NOW => .actNow,
  .MONEY => .money,
  .FYI => .fyi,
  .UNKNOWN => .unknown,
  null => .fyi,
};

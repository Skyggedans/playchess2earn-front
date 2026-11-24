import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/core/widgets/unread_dot.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_cta.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_destination.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notification_visuals.dart';
import 'package:playchess2earn/src/features/recording/integration/capture_adapter.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// One row of the notification centre, shared by the header dropdown and the
/// full-screen page.
///
/// The whole row is a tap target: it marks the notification read and follows
/// the server-composed [Notification.link] to the screen the notification is
/// about. Before this, seven of the types rendered as text with no handler at
/// all — a tournament alert or a Tribunal verdict was a dead end.
abstract class NotificationTile extends ConsumerWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    this.onNavigated,
    this._hasFooter = true,
  });

  factory NotificationTile.create({
    Key? key,
    required Notification notification,
    VoidCallback? onNavigated,
  }) {
    return switch (notification.type) {
      .inviteToGame => _InviteToGameNotificationTile(
        key: key,
        notification: notification,
        onNavigated: onNavigated,
      ),
      .gameAccepted => _GameAcceptedNotificationTile(
        key: key,
        notification: notification,
        onNavigated: onNavigated,
      ),
      .gameDeclined => _GameDeclinedNotificationTile(
        key: key,
        notification: notification,
        onNavigated: onNavigated,
      ),
      .yourMove => _YourMoveNotificationTile(
        key: key,
        notification: notification,
        onNavigated: onNavigated,
      ),
      .friendshipRequested => _FriendshipRequestedNotificationTile(
        key: key,
        notification: notification,
        onNavigated: onNavigated,
      ),
      .friendshipAccepted => _FriendshipAcceptedNotificationTile(
        key: key,
        notification: notification,
        onNavigated: onNavigated,
      ),
      .friendshipRemoved => _FriendshipRemovedNotificationTile(
        key: key,
        notification: notification,
        onNavigated: onNavigated,
      ),
      .friendshipDeclined => _FriendshipDeclinedNotificationTile(
        key: key,
        notification: notification,
        onNavigated: onNavigated,
      ),
      .followed => _FollowedNotificationTile(
        key: key,
        notification: notification,
        onNavigated: onNavigated,
      ),
      .directMessage => _DirectMessageNotificationTile(
        key: key,
        notification: notification,
        onNavigated: onNavigated,
      ),
      .autoWithdrawalFiled ||
      .autoWithdrawalApproved ||
      .autoWithdrawalPaused ||
      .depositCredited ||
      .gameStakeWon ||
      .gameStakeLost ||
      .tournamentGameReady ||
      .tournamentPrizeWon ||
      .tournamentStarting ||
      .tribunalVerdict ||
      .tribunalCaseOpened ||
      .tribunalAppealDecided ||
      .fairPlayRefundPaid ||
      .fairPlayVerdictOverturned ||
      .responsibleLimitRaised ||
      .responsibleBreakEnded ||
      .sponsorInvite ||
      .sponsorshipSettled ||
      .kycApproved ||
      .kycRejected ||
      .lobbyGameOutbid ||
      .puzzlePayoutCredited ||
      .puzzlePayoutRefused ||
      .unknown => _InfoNotificationTile(
        key: key,
        notification: notification,
        onNavigated: onNavigated,
      ),
    };
  }

  final Notification notification;

  /// Called after the row has navigated, so a host that draws over the page —
  /// the header dropdown — can close itself. Null on the full-screen page,
  /// where popping would take the page down with it.
  final VoidCallback? onNavigated;

  final bool _hasFooter;

  Widget buildContent(BuildContext context, Notification notification);

  Widget buildFooter(BuildContext context, Notification notification) =>
      const SizedBox.shrink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visual = notification.type.visual;

    return Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        // A read row keeps its shape but drops back to the page colour, so the
        // unread ones read as a group at a glance instead of one dot at a time.
        color: notification.read ? Palette.navy2 : Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(
          color: notification.read ? Palette.line : Palette.lineStrong,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadii.brMd,
          hoverColor: Palette.navy4,
          onTap: () => _open(context, ref),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: .start,
              spacing: 12,
              children: [
                GlyphBadge(
                  icon: visual.icon,
                  background: visual.background,
                  foreground: visual.color,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    spacing: 11,
                    children: [
                      if (notification.priority.isWorthLabelling)
                        PriorityPill(priority: notification.priority),
                      buildContent(context, notification),
                      if (notification.meta != null ||
                          notification.deadline != null)
                        _MetaBlock(notification: notification),
                      if (notification.cta case final cta?
                          when notification.link?.isNotEmpty ?? false)
                        _CtaButton(
                          cta: cta,
                          onPressed: () => _open(context, ref),
                        ),
                      if (_hasFooter)
                        Container(
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(color: Palette.line),
                            ),
                          ),
                          padding: const EdgeInsets.only(top: 11),
                          child: buildFooter(context, notification),
                        ),
                      _DestinationLine(link: notification.link),
                    ],
                  ),
                ),
                _TileRail(notification: notification),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final link = notification.link;

    await ref
        .read(notificationsControllerProvider.notifier)
        .markRead(notification);

    if (link == null || link.isEmpty || !context.mounted) return;

    context.go(link);
    onNavigated?.call();
  }
}

/// How long ago the row arrived, in the feed's own words.
///
/// The rail used to print a time of day whatever the row's age, so a row three
/// days old under the "Earlier" heading read as "14:05" — an hour of a day the
/// reader was never told. The ladder itself is shared with a profile's presence
/// line (`relativeTimeBucket`); only the vocabulary is the feed's.
String _timeLabel(BuildContext context, DateTime at) {
  final t = context.t.notifications.time;
  final (unit, value) = relativeTimeBucket(at);

  return switch (unit) {
    .justNow => t.now,
    .minutes => t.minutes(minutes: value),
    .hours => t.hours(hours: value),
    .yesterday => t.yesterday,
    .days => t.days(days: value),
    // Past a week the day is the honest resolution, and the rail is narrow.
    .onDate => DateFormat.MMMd(appDateLocale).format(at),
  };
}

/// "opens · Tournament ↗" — where a tap on the row goes (mockup `.nf-dest`).
///
/// Nothing at all for a link that names no screen this build knows: a guess
/// would be a promise the tap might not keep.
class _DestinationLine extends StatelessWidget {
  const _DestinationLine({required this.link});

  final String? link;

  @override
  Widget build(BuildContext context) {
    final destination = NotificationDestination.fromLink(link);

    if (destination == null) return const SizedBox.shrink();

    final t = context.t.notifications.destination;

    final name = switch (destination) {
      .lobby => t.lobby,
      .game => t.game,
      .tournament => t.tournament,
      .wallet => t.wallet,
      .withdrawal => t.withdrawal,
      .tribunal => t.tribunal,
      .appeal => t.appeal,
      .profile => t.profile,
      .settings => t.settings,
      .brand => t.brand,
      .messages => t.messages,
    };

    return Text(
      t.opens(destination: name),
      style: AppText.statusLabel.copyWith(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: .4,
      ),
    );
  }
}

/// The row's second line and, under it, the countdown to its deadline (mockup
/// `.nf-meta` + `.nf-timer`).
///
/// One block rather than two column children: a deadline that has gone draws
/// nothing, and as a child of its own beside the meta line it would still
/// leave the column's gap behind it.
class _MetaBlock extends StatelessWidget {
  const _MetaBlock({required this._notification});

  final Notification _notification;

  @override
  Widget build(BuildContext context) {
    final meta = _notification.meta;
    final deadline = _notification.deadline;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        if (meta != null) Text(meta, style: AppText.captionFaint),
        if (deadline != null)
          _Countdown(
            deadline: deadline,
            isStart: _notification.type == .tournamentStarting,
          ),
      ],
    );
  }
}

/// A live countdown to [_deadline], ticking once a second, gone once the
/// deadline has passed.
///
/// The last second shows until it has gone, as on the game clocks: 9:41.5 left
/// reads 9:42.
class _Countdown extends HookWidget {
  const _Countdown({required this._deadline, required this._isStart});

  final DateTime _deadline;

  /// A tournament's start reads "Starts in …"; anything else "… left".
  final bool _isStart;

  @override
  Widget build(BuildContext context) {
    final now = useNow();
    final left = _deadline.difference(now);

    if (left <= Duration.zero) return const SizedBox.shrink();

    final time = _countdownLabel(left);
    final t = context.t.notifications.row;

    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        mainAxisSize: .min,
        spacing: 5,
        children: [
          const Icon(Icons.schedule, size: 11, color: Palette.red),
          Text(
            _isStart ? t.startsIn(time: time) : t.timeLeft(time: time),
            style: AppText.statusLabel.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Palette.red,
            ),
          ),
        ],
      ),
    );
  }
}

/// `9:42` under the hour, `1:02:05` past it — whole seconds, rounded up.
String _countdownLabel(Duration left) {
  final seconds = (left.inMilliseconds / 1000).ceil();
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  final ss = (seconds % 60).toString().padLeft(2, '0');

  if (hours == 0) return '$minutes:$ss';

  return '$hours:${minutes.toString().padLeft(2, '0')}:$ss';
}

/// The button the server offers on the row (mockup `.nf-cta .nf-btn.go`). It
/// does what a tap on the row does — mark it read and follow its link — and
/// is only drawn when there is a link to follow.
class _CtaButton extends StatelessWidget {
  const _CtaButton({required this._cta, required this._onPressed});

  final NotificationCta _cta;
  final VoidCallback _onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.t.notifications.row.cta;

    final label = switch (_cta) {
      .makeMove => t.makeMove,
      .playGame => t.playGame,
      .openTournament => t.openTournament,
    };

    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: GoldButton(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        onPressed: _onPressed,
        child: Text(label, style: AppText.badge.copyWith(fontSize: 12)),
      ),
    );
  }
}

/// The right-hand rail: dismiss, time, and the unread marker.
class _TileRail extends ConsumerWidget {
  const _TileRail({required this.notification});

  final Notification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: .end,
      spacing: 6,
      children: [
        _CloseButton(notification),
        Text(
          _timeLabel(context, notification.createdAt),
          style: AppText.statusLabel,
        ),
        if (!notification.read) const UnreadDot(),
      ],
    );
  }
}

class _CloseButton extends ConsumerWidget {
  const _CloseButton(this._notification);

  final Notification _notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        hoverColor: Palette.navy4,
        onTap: () => ref
            .read(notificationsControllerProvider.notifier)
            .delete(_notification),
        child: const SizedBox(
          width: 22,
          height: 22,
          child: Icon(Icons.close, size: 13, color: Palette.inkDim),
        ),
      ),
    );
  }
}

class _SenderRow extends StatelessWidget {
  const _SenderRow({required this._notification, required this._action});

  final Notification _notification;
  final String _action;

  @override
  Widget build(BuildContext context) {
    final sender = _notification.fromUser;

    // The sender is optional on the wire, and this used to force-unwrap it —
    // one notification saved without `fu` took the whole bell down with it.
    if (sender == null) {
      return Text(_action, style: AppText.body);
    }

    return Wrap(
      spacing: 6,
      crossAxisAlignment: .center,
      children: [
        Text(sender.nickname, style: AppText.bodyBold),
        UserRating(rating: sender.rating ?? 1500),
        Text(_action, style: AppText.body),
      ],
    );
  }
}

class _GameRow extends StatelessWidget {
  const _GameRow({required this._notification});

  final Notification _notification;

  @override
  Widget build(BuildContext context) {
    final game = _notification.lobbyGame!;

    return Row(
      spacing: 7,
      children: [
        GameVariantAndTimeLimit(game: game),
        const Text('·', style: AppText.bodyDim),
        CoinAmount(amount: formatMoneyNoTrailingZeroes(game.bet), size: 13),
      ],
    );
  }
}

/// A sender line plus the game the notification is about — the shape most of
/// the game and friendship types share.
class _SenderTileContent extends StatelessWidget {
  const _SenderTileContent({required this.notification, required this.action});

  final Notification notification;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 11,
      children: [
        _SenderRow(notification: notification, action: action),
        if (notification.lobbyGame != null)
          _GameRow(notification: notification),
      ],
    );
  }
}

class _InviteToGameNotificationTile extends NotificationTile {
  const _InviteToGameNotificationTile({
    super.key,
    required super.notification,
    super.onNavigated,
  });

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderTileContent(
      notification: notification,
      action: context.t.notifications.notificationTile.invited,
    );
  }

  @override
  Widget buildFooter(BuildContext context, Notification notification) {
    return _NotificationFooter(
      notification: notification,
      onNavigated: onNavigated,
    );
  }
}

class _GameAcceptedNotificationTile extends NotificationTile {
  // No accept/decline footer: the game has already been accepted, and the
  // buttons offered the challenger a choice they no longer have.
  const _GameAcceptedNotificationTile({
    super.key,
    required super.notification,
    super.onNavigated,
  }) : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderTileContent(
      notification: notification,
      action: context.t.notifications.notificationTile.accepted,
    );
  }
}

class _GameDeclinedNotificationTile extends NotificationTile {
  const _GameDeclinedNotificationTile({
    super.key,
    required super.notification,
    super.onNavigated,
  }) : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderTileContent(
      notification: notification,
      action: context.t.notifications.notificationTile.gameDeclined,
    );
  }
}

class _YourMoveNotificationTile extends NotificationTile {
  const _YourMoveNotificationTile({
    super.key,
    required super.notification,
    super.onNavigated,
  }) : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderTileContent(
      notification: notification,
      action: context.t.notifications.notificationTile.yourMove,
    );
  }
}

class _FriendshipRequestedNotificationTile extends NotificationTile {
  const _FriendshipRequestedNotificationTile({
    super.key,
    required super.notification,
    super.onNavigated,
  });

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderRow(
      notification: notification,
      action: context.t.notifications.notificationTile.friendRequested,
    );
  }

  @override
  Widget buildFooter(BuildContext context, Notification notification) {
    return _NotificationFooter(
      notification: notification,
      onNavigated: onNavigated,
    );
  }
}

class _FriendshipAcceptedNotificationTile extends NotificationTile {
  const _FriendshipAcceptedNotificationTile({
    super.key,
    required super.notification,
    super.onNavigated,
  }) : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderRow(
      notification: notification,
      action: context.t.notifications.notificationTile.friendAccepted,
    );
  }
}

class _FriendshipRemovedNotificationTile extends NotificationTile {
  const _FriendshipRemovedNotificationTile({
    super.key,
    required super.notification,
    super.onNavigated,
  }) : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderRow(
      notification: notification,
      action: context.t.notifications.notificationTile.friendRemoved,
    );
  }
}

class _FriendshipDeclinedNotificationTile extends NotificationTile {
  const _FriendshipDeclinedNotificationTile({
    super.key,
    required super.notification,
    super.onNavigated,
  }) : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderRow(
      notification: notification,
      action: context.t.notifications.notificationTile.friendDeclined,
    );
  }
}

class _FollowedNotificationTile extends NotificationTile {
  const _FollowedNotificationTile({
    super.key,
    required super.notification,
    super.onNavigated,
  }) : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderRow(
      notification: notification,
      action: context.t.notifications.notificationTile.followed,
    );
  }
}

/// Who wrote, and what they wrote.
///
/// Not the info tile: a message without its sender is the one row where the
/// generic shape loses the only thing worth reading. The server debounces this
/// to one notification per unread run, so [Notification.message] is the first
/// line of the burst, not the last.
class _DirectMessageNotificationTile extends NotificationTile {
  const _DirectMessageNotificationTile({
    super.key,
    required super.notification,
    super.onNavigated,
  }) : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 11,
      children: [
        _SenderRow(
          notification: notification,
          action: context.t.notifications.notificationTile.directMessage,
        ),
        if (notification.message != null)
          Text(
            notification.message!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.body.copyWith(color: Palette.inkDim),
          ),
      ],
    );
  }
}

/// The tile for every type whose content is a headline plus the
/// server-composed [Notification.message] — tournaments, the Tribunal, wallet
/// movements, and the [NotificationType.unknown] fallback for a type this
/// build doesn't recognise at all, which still renders whatever message it
/// carried rather than showing nothing.
class _InfoNotificationTile extends NotificationTile {
  const _InfoNotificationTile({
    super.key,
    required super.notification,
    super.onNavigated,
  }) : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 11,
      children: [
        Text(_labelFor(context, notification.type), style: AppText.bodyBold),
        if (notification.message != null)
          Text(
            notification.message!,
            style: AppText.body.copyWith(color: _messageColor(notification)),
          ),
        if (notification.lobbyGame != null)
          _GameRow(notification: notification),
      ],
    );
  }

  /// Money reads in its own colour: the amount is the whole content of a
  /// settled-stake or deposit row (`.nf-amt.pos` / `.neg`).
  Color _messageColor(Notification notification) => switch (notification.type) {
    .gameStakeWon || .depositCredited => Palette.green,
    .gameStakeLost => Palette.red,
    _ => Palette.inkDim,
  };

  String _labelFor(BuildContext context, NotificationType type) {
    final t = context.t.notifications.notificationTile;

    return switch (type) {
      .autoWithdrawalFiled => t.autoWithdrawalFiled,
      .autoWithdrawalApproved => t.autoWithdrawalApproved,
      .autoWithdrawalPaused => t.autoWithdrawalPaused,
      .depositCredited => t.depositCredited,
      .gameStakeWon => t.gameStakeWon,
      .gameStakeLost => t.gameStakeLost,
      .tournamentGameReady => t.tournamentGameReady,
      .tournamentPrizeWon => t.tournamentPrizeWon,
      .tournamentStarting => t.tournamentStarting,
      .tribunalVerdict => t.tribunalVerdict,
      .tribunalCaseOpened => t.tribunalCaseOpened,
      .tribunalAppealDecided => t.tribunalAppealDecided,
      .fairPlayRefundPaid => t.fairPlayRefundPaid,
      .fairPlayVerdictOverturned => t.fairPlayVerdictOverturned,
      .responsibleLimitRaised => t.responsibleLimitRaised,
      .responsibleBreakEnded => t.responsibleBreakEnded,
      .sponsorInvite => t.sponsorInvite,
      .sponsorshipSettled => t.sponsorshipSettled,
      .kycApproved => t.kycApproved,
      .kycRejected => t.kycRejected,
      .lobbyGameOutbid => t.lobbyGameOutbid,
      .puzzlePayoutCredited => t.puzzlePayoutCredited,
      .puzzlePayoutRefused => t.puzzlePayoutRefused,
      _ => t.unknown,
    };
  }
}

class _NotificationFooter extends HookConsumerWidget {
  const _NotificationFooter({
    required this._notification,
    required this._onNavigated,
  });

  final Notification _notification;
  final VoidCallback? _onNavigated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Accept's busy flag. A recorded invite asks for its capture in the
    // press, and the browser's picker stays open for as long as the player
    // takes.
    final isAccepting = useRef(false);

    /// Accepts the invite. A recorded challenge asks for the screen, the
    /// camera and the microphone in the press itself, before the accept — the
    /// screen picker needs the click's user activation — and accepts through
    /// the lobby with what the browser can share declared. A source the
    /// browser refused accepts nothing and leaves the invite in the bell.
    Future<void> accept() async {
      if (isAccepting.value) return;

      // Busy from the press, before the grant is asked for: a second press
      // while the picker is open must neither ask again nor be refused as a
      // second table.
      isAccepting.value = true;

      try {
        final game = _notification.lobbyGame;

        if (game != null && game.recordable) {
          await _acceptRecorded(context, ref, gameId: game.id);
        } else {
          await _acceptUnrecorded(context, ref, gameId: game?.id);
        }
      } finally {
        if (context.mounted) isAccepting.value = false;
      }
    }

    return Row(
      children: [
        // Flexible, not a bare Text: the stamp is the least important thing in
        // this row, and the two actions beside it are the point. A fixed cell
        // here overflowed the row the moment the stamp stopped being a
        // three-letter weekday.
        Flexible(
          child: Text(
            _timeLabel(context, _notification.createdAt),
            style: AppText.caption,
            maxLines: 1,
            overflow: .ellipsis,
          ),
        ),
        const Spacer(),
        _FooterAction(
          icon: Icons.check,
          label: context.t.common.accept,
          color: Palette.green,
          onPressed: accept,
        ),
        _FooterAction(
          icon: Icons.close,
          label: context.t.common.decline,
          color: Palette.red,
          onPressed: () => ref
              .read(notificationsControllerProvider.notifier)
              .decline(_notification),
        ),
      ],
    );
  }

  /// Seats the player at the recorded game [gameId] through the capture
  /// grant, asked for before anything is awaited.
  ///
  /// The tile can be gone before the accept is: the bell closed while the
  /// browser asked, or the tile left it the moment the accept went out. So
  /// everything used after the first await is taken here, from what outlives
  /// the tile — the app's container for the accept, the router, the app's
  /// messenger, and the root navigator's context for the sentences.
  Future<void> _acceptRecorded(
    BuildContext context,
    WidgetRef ref, {
    required String gameId,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final router = GoRouter.of(context);
    final snack = AppSnack.of(context);
    final host = Navigator.of(context, rootNavigator: true).context;
    final onNavigated = _onNavigated;
    final CaptureSeating<void> seating;

    try {
      // Nothing is awaited before this: the screen is asked for first, in the
      // click's user activation.
      seating = await ref
          .read(captureGrantProvider.notifier)
          .seat(
            isRecordable: true,
            // Through the app's container, not this tile's ref, which is dead
            // once the tile is: bootstrap keeps the controller for the whole
            // session.
            call: (screenCapable) => container
                .read(notificationsControllerProvider.notifier)
                .acceptRecordedChallenge(
                  _notification,
                  screenCapable: screenCapable,
                ),
            seatOf: (_) => .seated(gameId),
          );
    } catch (error) {
      if (host.mounted) {
        snack.error(
          fullTableHeldText(host, error) ??
              host.t.notifications.notificationTile.acceptError,
        );
      }

      return;
    }

    // Outside the try: whatever goes wrong from here on, the seat was taken,
    // and it is never told as a refused accept.
    if (!host.mounted) return;

    switch (seating) {
      case CaptureSeatRefused(:final refusal):
        snack.error(captureRefusalText(host, refusal));
      case CaptureSeated():
        router.go('/$gameId');
        onNavigated?.call();
    }
  }

  /// Accepts an invite with nothing to record — or a friend request — through
  /// the bell's own accept, as it always has.
  Future<void> _acceptUnrecorded(
    BuildContext context,
    WidgetRef ref, {
    required String? gameId,
  }) async {
    await ref
        .read(notificationsControllerProvider.notifier)
        .accept(_notification);

    if (!context.mounted || gameId == null) return;

    context.go('/$gameId');
    _onNavigated?.call();
  }
}

class _FooterAction extends StatelessWidget {
  const _FooterAction({
    required this._icon,
    required this._label,
    required this._color,
    required this._onPressed,
  });

  final IconData _icon;
  final String _label;
  final Color _color;
  final VoidCallback _onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: _color,
        textStyle: AppText.actionStrong,
      ),
      icon: Icon(_icon, size: 16, color: _color),
      label: Text(_label),
      onPressed: _onPressed,
    );
  }
}

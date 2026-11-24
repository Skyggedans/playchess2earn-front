import 'package:flutter/material.dart' hide Notification;
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_priority.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';

/// The icon and tint a notification type wears in the list (mockup
/// `NOTIF_TYPES`, `.nf-tile.*`).
///
/// One table rather than a colour picked at each tile: the badge is how a user
/// tells a settled stake from a friend request without reading either, so the
/// same type must look the same everywhere it appears.
typedef NotificationVisual = ({IconData icon, Color background, Color color});

extension NotificationTypeVisuals on NotificationType {
  NotificationVisual get visual => switch (this) {
    // Green — a board is live and waiting on you.
    .yourMove || .tournamentGameReady => (
      icon: Icons.schedule_rounded,
      background: Palette.greenFill16,
      color: Palette.green,
    ),
    .gameStakeWon => (
      icon: Icons.check_circle_outline_rounded,
      background: Palette.greenFill16,
      color: Palette.green,
    ),
    .friendshipAccepted => (
      icon: Icons.person_add_alt_1_rounded,
      background: Palette.greenFill16,
      color: Palette.green,
    ),

    // Gold — a challenge or money arriving.
    .inviteToGame => (
      icon: Icons.outlined_flag_rounded,
      background: Palette.yellowFill16,
      color: Palette.yellow,
    ),
    .gameAccepted => (
      icon: Icons.sports_esports_outlined,
      background: Palette.yellowFill16,
      color: Palette.yellow,
    ),
    .depositCredited => (
      icon: Icons.add_circle_outline_rounded,
      background: Palette.yellowFill16,
      color: Palette.yellow,
    ),
    .tournamentStarting || .tournamentPrizeWon => (
      icon: Icons.emoji_events_outlined,
      background: Palette.yellowFill16,
      color: Palette.yellow,
    ),
    // Gold, not the Tribunal blue below: a decision on YOUR appeal is the one
    // Tribunal event that is about the reader rather than about the queue, and
    // it is the last word on whether their account comes back.
    .tribunalAppealDecided => (
      icon: Icons.gavel_rounded,
      background: Palette.yellowFill16,
      color: Palette.yellow,
    ),

    // Green and money-shaped, not gavel-shaped: for the person receiving it
    // this is a refund landing, and the case behind it was somebody else's.
    .fairPlayRefundPaid || .puzzlePayoutCredited => (
      icon: Icons.savings_outlined,
      background: Palette.greenFill16,
      color: Palette.green,
    ),

    // Red — something went against you, or was refused.
    .gameStakeLost => (
      icon: Icons.remove_circle_outline_rounded,
      background: Palette.redFill16,
      color: Palette.red,
    ),
    .gameDeclined || .friendshipDeclined || .friendshipRemoved => (
      icon: Icons.close_rounded,
      background: Palette.redFill16,
      color: Palette.red,
    ),
    .autoWithdrawalPaused => (
      icon: Icons.pause_circle_outline_rounded,
      background: Palette.redFill16,
      color: Palette.red,
    ),
    // The gavel, in red: a payout refused after review is a case against the
    // reader, and the row leads to it.
    .puzzlePayoutRefused => (
      icon: Icons.gavel_rounded,
      background: Palette.redFill16,
      color: Palette.red,
    ),

    // Blue — money moving out, and the quiet social ones.
    .autoWithdrawalFiled || .autoWithdrawalApproved => (
      icon: Icons.logout_rounded,
      background: Palette.blueFill16,
      color: Palette.blue,
    ),
    .friendshipRequested || .followed => (
      icon: Icons.person_outline_rounded,
      background: Palette.blueFill16,
      color: Palette.blue,
    ),
    // Tribunal blue: news about a case, not about the reader's money — the
    // refund it paid them stands either way.
    .tribunalVerdict || .tribunalCaseOpened || .fairPlayVerdictOverturned => (
      icon: Icons.shield_outlined,
      background: Palette.blueFill16,
      color: Palette.blue,
    ),

    // Caution — the self-limit band. Neither gold (which would dress a limit
    // change as a reward) nor red (which would read as a refusal).
    .responsibleLimitRaised => (
      icon: Icons.tune_rounded,
      background: Palette.cautionFill12,
      color: Palette.caution,
    ),
    .responsibleBreakEnded => (
      icon: Icons.hourglass_bottom_rounded,
      background: Palette.cautionFill12,
      color: Palette.caution,
    ),

    // Blue — a capability you did not have a second ago.
    .sponsorInvite => (
      icon: Icons.badge_outlined,
      background: Palette.blueFill16,
      color: Palette.blue,
    ),
    // Gold — a brand's money actually moved.
    .sponsorshipSettled => (
      icon: Icons.receipt_long_outlined,
      background: Palette.yellowFill16,
      color: Palette.yellow,
    ),
    // Blue, with the header's own mail glyph: the badge and the bell row have
    // to read as the same thing.
    .directMessage => (
      icon: Icons.mail_outline_rounded,
      background: Palette.blueFill16,
      color: Palette.blue,
    ),
    // Green — a gate that was closed is open.
    .kycApproved => (
      icon: Icons.verified_user_outlined,
      background: Palette.greenFill16,
      color: Palette.green,
    ),
    // Not red: a document that did not pass is something to redo, not a
    // sanction, and the row should not read as one.
    .kycRejected => (
      icon: Icons.assignment_late_outlined,
      background: Palette.yellowFill16,
      color: Palette.yellow,
    ),

    // The lobby's own boost glyph, in the boost's own colour: the row is about
    // a bid, and the control it sends the reader to is the gold one.
    .lobbyGameOutbid => (
      icon: Icons.bolt,
      background: Palette.yellowFill16,
      color: Palette.yellow,
    ),

    // A type this build has never heard of still gets a badge rather than a
    // hole in the row.
    .unknown => (
      icon: Icons.notifications_none_rounded,
      background: Palette.navy4,
      color: Palette.inkDim,
    ),
  };
}

/// The pill colours for the three priority bands (`.nf-prio.p1/p2/p3`).
typedef PriorityVisual = ({Color background, Color color});

extension NotificationPriorityVisuals on NotificationPriority {
  PriorityVisual get visual => switch (this) {
    .actNow => (background: Palette.redFill16, color: Palette.red),
    .money => (background: Palette.yellowFill16, color: Palette.yellow),
    .fyi || .unknown => (background: Palette.navy4, color: Palette.inkDim),
  };

  /// Whether the band is worth calling out on the row itself.
  ///
  /// Only the two that change what the reader should do about it. Labelling
  /// every row "FYI" would put a badge on the majority of the list and cost
  /// the other two the contrast that makes them mean anything.
  bool get isWorthLabelling => this == .actNow || this == .money;

  String label(BuildContext context) {
    final t = context.t.notifications.priority;

    return switch (this) {
      .actNow => t.actNow,
      .money => t.money,
      .fyi || .unknown => t.fyi,
    };
  }
}

/// The band badge on a notification row (`.nf-prio`).
class PriorityPill extends StatelessWidget {
  const PriorityPill({super.key, required this.priority});

  final NotificationPriority priority;

  @override
  Widget build(BuildContext context) {
    final visual = priority.visual;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        priority.label(context).toUpperCase(),
        style: AppText.statusLabel.copyWith(
          fontSize: 10,
          letterSpacing: .5,
          color: visual.color,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart' hide Notification;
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
    .tribunalVerdict || .tribunalCaseOpened => (
      icon: Icons.shield_outlined,
      background: Palette.blueFill16,
      color: Palette.blue,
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
}

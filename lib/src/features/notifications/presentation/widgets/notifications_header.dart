import 'package:flutter/material.dart' hide Notification;
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/window_size_class.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';

/// The strip above the list (`.nf-head`), shared by the dropdown and the page:
/// the title, how many are unread, "mark all read", and the way through to the
/// per-category settings.
class NotificationsHeader extends ConsumerWidget {
  const NotificationsHeader({super.key, this.onNavigated, this.onOpenSettings});

  /// Lets the header close the surface it is drawn in after sending the user
  /// to Settings — see [NotificationTile.onNavigated].
  final VoidCallback? onNavigated;

  /// What the gear does where the host has the matrix to hand — the dropdown
  /// swaps to its settings panel. Null sends the user to Settings instead.
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.notifications.notificationsCard;
    final unreadCount = ref.watch(unreadNotificationsCountProvider).value ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 6, 10),
      child: Row(
        spacing: 9,
        children: [
          // Title and pill share one Expanded rather than sitting beside a
          // Spacer. Two flexing children split the row between them and the
          // Spacer won: "Notifications" ellipsised to "Notifica…" on a phone
          // with empty space sitting right next to it.
          Expanded(
            child: Row(
              spacing: 9,
              children: [
                Flexible(
                  child: Text(
                    t.title,
                    style: AppText.menuTitle,
                    overflow: .ellipsis,
                  ),
                ),
                if (unreadCount > 0) _NewCountPill(count: unreadCount),
              ],
            ),
          ),
          if (unreadCount > 0) const _MarkAllReadAction(),
          IconButton(
            icon: const Icon(Icons.settings_outlined, size: 17),
            color: Palette.inkDim,
            tooltip: t.settingsTooltip,
            visualDensity: .compact,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: EdgeInsets.zero,
            onPressed:
                onOpenSettings ??
                () {
                  context.go('/settings/notifications');
                  onNavigated?.call();
                },
          ),
        ],
      ),
    );
  }
}

/// "Mark all read", labelled where there is room and icon-only where there
/// isn't.
///
/// The label plus the title, the count pill and the gear overflowed a 390px
/// header by 231px — the mockup drops to the bare check on the phone for
/// exactly this reason.
class _MarkAllReadAction extends ConsumerWidget {
  const _MarkAllReadAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.notifications.notificationsCard;

    void markAllRead() =>
        ref.read(notificationsControllerProvider.notifier).markAllRead();

    if (context.isCompact) {
      return IconButton(
        icon: const Icon(Icons.check, size: 17),
        color: Palette.yellow,
        tooltip: t.markAllRead,
        visualDensity: .compact,
        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
        padding: EdgeInsets.zero,
        onPressed: markAllRead,
      );
    }

    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: Palette.yellow,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: Size.zero,
        tapTargetSize: .shrinkWrap,
        textStyle: AppText.captionStrong,
      ),
      icon: const Icon(Icons.check, size: 13, color: Palette.yellow),
      label: Text(t.markAllRead),
      onPressed: markAllRead,
    );
  }
}

class _NewCountPill extends StatelessWidget {
  const _NewCountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        gradient: primaryGradient,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        context.t.notifications.notificationsCard.newCount(count: count),
        style: AppText.pill.copyWith(color: Palette.onPrimary),
      ),
    );
  }
}

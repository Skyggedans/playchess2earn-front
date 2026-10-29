import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notification_tile.dart';

/// The notification feed, without any surface chrome: grouped Today / Earlier,
/// with its own loading, empty and error states.
///
/// Shared verbatim by the header dropdown and the full-screen page — the same
/// reuse split `PlayersFilterRail` uses between the desktop rail and the mobile
/// sheet — so the two surfaces cannot drift.
class NotificationsList extends ConsumerWidget {
  const NotificationsList({super.key, this.onNavigated});

  final VoidCallback? onNavigated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(notificationsControllerProvider)
        .when(
          skipLoadingOnReload: true,
          data: (notifications) => notifications.isEmpty
              ? const NotificationsEmpty()
              : _Groups(notifications: notifications, onNavigated: onNavigated),
          loading: () => const _Loading(),
          // Previously this fell through the same `orElse` as the empty case,
          // so a stream that had failed told the user they were all caught up.
          error: (_, _) => const _Error(),
        );
  }
}

class _Groups extends StatelessWidget {
  const _Groups({required this.notifications, required this.onNavigated});

  final IList<Notification> notifications;
  final VoidCallback? onNavigated;

  @override
  Widget build(BuildContext context) {
    final t = context.t.notifications.groups;
    final now = DateTime.now();
    final today = notifications.where((n) => _isToday(n.createdAt, now));
    final earlier = notifications.where((n) => !_isToday(n.createdAt, now));

    // The groups and their tiles are keyed, so a notification arriving over
    // STOMP — or Today opening above Earlier — never hands a tile's state to
    // another notification. An Accept busy while the browser asks for the
    // capture stays with its own invite, and its tile stays mounted.
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        if (today.isNotEmpty)
          _Group(
            key: const ValueKey('today'),
            label: t.today,
            notifications: today,
            onNavigated: onNavigated,
          ),
        if (earlier.isNotEmpty)
          _Group(
            key: const ValueKey('earlier'),
            label: t.earlier,
            notifications: earlier,
            onNavigated: onNavigated,
          ),
        const _LoadMore(),
      ],
    );
  }

  /// Same calendar day in the reader's local time — not "within 24 hours".
  /// A notification from 11pm last night belongs under Earlier at 1am, which
  /// is what "Today" means to the person reading it.
  bool _isToday(DateTime when, DateTime now) {
    final local = when.toLocal();

    return local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
  }
}

class _Group extends StatelessWidget {
  const _Group({
    super.key,
    required this.label,
    required this.notifications,
    required this.onNavigated,
  });

  final String label;
  final Iterable<Notification> notifications;
  final VoidCallback? onNavigated;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Text(
            label.toUpperCase(),
            style: AppText.label.copyWith(
              fontSize: 10,
              letterSpacing: 1.2,
              color: Palette.inkFaint,
            ),
          ),
        ),
        for (final notification in notifications)
          NotificationTile.create(
            key: ValueKey(notification.id),
            notification: notification,
            onNavigated: onNavigated,
          ),
      ],
    );
  }
}

class _LoadMore extends ConsumerWidget {
  const _LoadMore();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(notificationsControllerProvider.notifier);

    if (!controller.hasMore) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Palette.yellow,
          textStyle: AppText.captionStrong,
        ),
        onPressed: controller.loadMore,
        child: Text(context.t.notifications.notificationsCard.loadMore),
      ),
    );
  }
}

/// The "nothing to see" state (`.nf-empty`), also used by the mobile page.
class NotificationsEmpty extends StatelessWidget {
  const NotificationsEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.notifications.notificationsCard;

    return Center(
      child: ConstrainedBox(
        // The panel is narrow; the copy reads better wrapped early than run to
        // the full width of a dropdown.
        constraints: const BoxConstraints(maxWidth: 250),
        child: EmptyState(
          title: t.empty,
          subtitle: t.emptySub,
          // The round badge stays custom. Every other empty state in the app
          // now uses the square GlyphBadge, and folding this one in with them
          // would be a visual change to a shipped screen smuggled in under a
          // refactor — a decision to take on its own, not as a side effect.
          badge: const _EmptyBadge(),
          action: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Palette.yellow,
              textStyle: AppText.captionStrong,
            ),
            onPressed: () => context.go('/'),
            child: Text(t.emptyCta),
          ),
          padding: const EdgeInsets.fromLTRB(26, 44, 26, 38),
        ),
      ),
    );
  }
}

/// The inbox's own round mark (`.nf-empty` in the mockup).
class _EmptyBadge extends StatelessWidget {
  const _EmptyBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: Palette.navy3,
        shape: .circle,
        border: Border.all(color: Palette.line),
      ),
      child: const Icon(
        Icons.notifications_none_rounded,
        size: 24,
        color: Palette.yellow,
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 100,
      child: Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: Palette.yellow,
          ),
        ),
      ),
    );
  }
}

class _Error extends ConsumerWidget {
  const _Error();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.notifications.notificationsCard;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 32),
      child: Column(
        mainAxisSize: .min,
        spacing: 8,
        children: [
          Text(
            t.loadError,
            style: AppText.bodyBold.copyWith(color: Palette.inkDim),
            textAlign: .center,
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Palette.yellow,
              textStyle: AppText.captionStrong,
            ),
            onPressed: () => ref.invalidate(notificationsControllerProvider),
            child: Text(t.retry),
          ),
        ],
      ),
    );
  }
}

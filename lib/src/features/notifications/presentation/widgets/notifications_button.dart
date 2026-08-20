import 'package:badges/badges.dart';
import 'package:flexible_dropdown/flexible_dropdown.dart';
import 'package:flutter/material.dart' hide Notification, Badge;
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/window_size_class.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// The header bell.
///
/// On a compact window the bell navigates to `/notifications` rather than
/// opening the dropdown: the overlay is a fixed 404px, which on a phone is
/// wider than the viewport it is drawn over. `MainIcons` has no size logic of
/// its own, so the branch belongs here.
class NotificationsButton extends HookConsumerWidget {
  const NotificationsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(currentUserProvider);

    final unreadNotificationsCount = ref.watch(
      unreadNotificationsCountProvider,
    );

    return authUserAsync.maybeWhen(
      data: (authUser) {
        if (authUser == null) return const SizedBox.shrink();

        final badge = _BellBadge(
          unreadCount: unreadNotificationsCount.value ?? 0,
        );

        if (context.isCompact) {
          return IconButton(
            icon: badge,
            onPressed: () => context.go('/notifications'),
          );
        }

        return FlexibleDropdown(
          animationType: .scaleY,
          animationAlignment: Alignment.topRight,
          barrierShape: .headerTrans,
          duration: const Duration(milliseconds: 200),
          overlayChild: const NotificationsCard(),
          child: IgnorePointer(child: badge),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

/// The bell glyph with its unread count.
///
/// Kept separate from the surface decision above so the compact and wide
/// branches cannot end up with two subtly different badges.
class _BellBadge extends StatelessWidget {
  const _BellBadge({required this.unreadCount});

  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    return Badge(
      badgeContent: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 12, minHeight: 12),
        child: Center(
          child: Text(
            unreadCount > 0 ? unreadCount.toString() : '',
            style: context.appText.badge.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
      ),
      badgeStyle: BadgeStyle(
        badgeColor: Palette.red,
        borderRadius: BorderRadius.circular(999),
        borderSide: const BorderSide(color: Palette.navy1, width: 2),
        elevation: 0,
        padding: const EdgeInsets.all(2),
        shape: .square,
      ),
      ignorePointer: true,
      onTap: () {},
      position: BadgePosition.topEnd(top: 2, end: 2),
      showBadge: unreadCount > 0,
      child: const Icon(Icons.notifications),
    );
  }
}

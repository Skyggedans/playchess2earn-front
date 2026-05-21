import 'package:badges/badges.dart';
import 'package:flexible_dropdown/flexible_dropdown.dart';
import 'package:flutter/material.dart' hide Notification, Badge;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:playchess2earn/src/features/notifications/presentation/controllers/notifications.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';

class NotificationsButton extends HookConsumerWidget {
  const NotificationsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(authControllerProvider);
    final unreadNotificationsCount = ref.watch(
      unreadNotificationsCountProvider,
    );
    return authUserAsync.maybeWhen(
      data: (authUser) {
        return authUser != null
            ? FlexibleDropdown(
                animationType: AnimationType.scaleY,
                animationAlignment: Alignment.topRight,
                barrierShape: BarrierShape.headerTrans,
                duration: const Duration(milliseconds: 200),
                overlayChild: NotificationsCard(userId: authUser.id),
                child: IgnorePointer(
                  child: Badge(
                    badgeContent: Text(
                      (unreadNotificationsCount.value ?? 0) > 0
                          ? unreadNotificationsCount.value.toString()
                          : '',
                      style: context.appText.badge,
                    ),
                    badgeStyle: BadgeStyle(
                      badgeColor: context.appColors.primarySwatch.shade700,
                      borderRadius: BorderRadius.circular(2),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      shape: BadgeShape.square,
                    ),
                    ignorePointer: true,
                    onTap: () {},
                    position: BadgePosition.topEnd(top: 4, end: 4),
                    showBadge: (unreadNotificationsCount.value ?? 0) > 0,
                    child: IconButton(
                      icon: const Icon(Icons.notifications),
                      onPressed: () {},
                    ),
                  ),
                ),
              )
            : const SizedBox.shrink();
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

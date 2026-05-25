import 'package:badges/badges.dart';
import 'package:boxicons/boxicons.dart';
import 'package:flexible_dropdown/flexible_dropdown.dart';
import 'package:flutter/material.dart' hide Notification, Badge;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/running_games/presentation/widgets/running_games_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

class RunningGamesButton extends HookConsumerWidget {
  const RunningGamesButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(currentUserProvider);

    return authUserAsync.maybeWhen(
      data: (authUser) {
        return authUser != null
            ? FlexibleDropdown(
                animationType: .scaleY,
                animationAlignment: Alignment.topRight,
                barrierShape: .headerTrans,
                duration: const Duration(milliseconds: 200),
                overlayChild: RunningGamesCard(userId: authUser.id),
                child: IgnorePointer(
                  child: Badge(
                    badgeContent: Text('', style: context.appText.badge),
                    badgeStyle: BadgeStyle(
                      badgeColor: context.appColors.primarySwatch.shade700,
                      borderRadius: BorderRadius.circular(2),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      shape: .square,
                    ),
                    ignorePointer: true,
                    onTap: () {},
                    position: BadgePosition.topEnd(top: 4, end: 4),
                    showBadge: false,
                    child: IconButton(
                      icon: const Icon(Boxicons.bxs_chess),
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

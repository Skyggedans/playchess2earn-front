import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/create_game/integration/draft.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/recording/integration/capture_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// "Find an opponent now" — the catalog's way out of the list.
///
/// The button hands the seeded draft to the pre-game screen exactly as the
/// create-game panel's own "find an opponent" does, rather than opening a second
/// path into matchmaking: an automatic pairing is not a board posting, and two
/// places must not both write a lobby row. Signed-out visitors go to sign-in
/// first, because matchmaking is authenticated all the way down.
///
/// A staked draft is a Full search, and the pre-game screen has no click to
/// ask for the screen, the camera and the microphone in, so this button asks
/// in its own, as the form's does. A source refused there is said in a toast
/// and the player stays on the list.
class QuickMatchCard extends ConsumerWidget {
  const QuickMatchCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rail = context.t.players.rail;
    final online = ref.watch(playersStatsProvider).value?.online;
    final isSignedIn = ref.watch(currentUserProvider).value != null;

    Future<void> findOpponent() async {
      if (!isSignedIn) {
        const SignInRoute(from: '/players').go(context);

        return;
      }

      ref.read(newGameDraftProvider.notifier).reset();

      // A staked draft is Full, and the search page cannot ask for its
      // capture: nothing awaited before this, so the picker gets the click.
      final isRecordable = ref.read(newGameDraftProvider).recordable;

      if (isRecordable && !await askForSearchCapture(context, ref)) return;

      if (context.mounted) const PlayRoute().go(context);
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          // 155° in the design, which is this pair of corners.
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Palette.navy3, Palette.navy2],
        ),
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(rail.quickTitle, style: AppText.h3),
          const SizedBox(height: 7),
          Text(rail.quickSub, style: AppText.bodyDim.copyWith(height: 1.45)),
          const SizedBox(height: 15),
          Row(
            children: [
              const _PulseDot(),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  rail.quickOnline(
                    n: online ?? 0,
                    count: appDecimal().format(online ?? 0),
                  ),
                  overflow: .ellipsis,
                  style: AppText.captionStrong.copyWith(color: Palette.inkDim),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GoldButton(
            onPressed: findOpponent,
            expand: true,
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Row(
              mainAxisSize: .min,
              children: [
                const Icon(Icons.bolt, size: 16),
                const SizedBox(width: 9),
                Text(rail.quickCta),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The design's `qpPulse`: a green dot with a ring that expands to 7px and
/// fades over the first 70% of a two-second loop, then holds clear.
///
/// Its own widget rather than [GreenDot] with an animation bolted on — that one
/// is static and the hero uses it, and the ring here is a box-shadow that grows
/// past the dot's own bounds.
class _PulseDot extends HookWidget {
  const _PulseDot();

  @override
  Widget build(BuildContext context) {
    final controller = useAnimationController(
      duration: const Duration(seconds: 2),
    )..repeat();

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final progress = math.min(controller.value / .7, 1.0);

        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: Palette.green,
            shape: .circle,
            boxShadow: [
              BoxShadow(
                color: Palette.green.withValues(alpha: .5 * (1 - progress)),
                spreadRadius: 7 * progress,
              ),
            ],
          ),
        );
      },
    );
  }
}

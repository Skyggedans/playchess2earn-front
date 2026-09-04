import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/demos/demo_frame.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';

/// The top live game, shown board-first, with a jump to the full Watch hub.
class WatchLiveDemo extends ConsumerWidget {
  const WatchLiveDemo({super.key, required this._onOpenWatch});

  final VoidCallback _onOpenWatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.landing.demos;
    final game = topLiveGame(ref);

    if (game == null) {
      return DemoEmpty(label: t.watchNoLive);
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: LiveGameCard(key: ValueKey(game.id), snapshot: game),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: _onOpenWatch,
            behavior: .opaque,
            child: Text(
              '${t.watchOpen} →',
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
        ),
      ],
    );
  }
}

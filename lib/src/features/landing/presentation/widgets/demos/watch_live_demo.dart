import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/demos/demo_frame.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/watch/integration/blocks.dart';

/// The top live game, board beside its spectators' room.
///
/// The chat is the real room — the same public topic the game page opens — so a
/// visitor who has not signed up reads what the people actually watching are
/// saying, rather than a scripted feed. Reading is public; posting is where the
/// panel asks for an account.
class WatchLiveDemo extends ConsumerWidget {
  const WatchLiveDemo({super.key, required this._onOpenWatch});

  final VoidCallback _onOpenWatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.landing.demos;
    final feed = topLiveGame(ref);

    // Three answers, three lines. "Check back soon" is only true of a feed that
    // has actually answered and had nothing on it.
    if (feed.hasError) return const DemoFeedError();

    if (!feed.hasValue) return const DemoFeedConnecting();

    final game = feed.value;

    if (game == null) {
      return DemoEmpty(label: t.watchNoLive);
    }

    final board = _BoardColumn(game: game, onOpenWatch: _onOpenWatch);
    final chat = _ChatColumn(game: game);

    return AdaptiveArea(
      at: Breakpoints.laptop,
      narrow: (_) => Column(
        crossAxisAlignment: .stretch,
        children: [board, const SizedBox(height: 20), chat],
      ),
      wide: (_) => Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(flex: 5, child: board),
          const SizedBox(width: 24),
          Expanded(flex: 4, child: chat),
        ],
      ),
    );
  }
}

class _BoardColumn extends StatelessWidget {
  const _BoardColumn({required this._game, required this._onOpenWatch});

  final GameState _game;
  final VoidCallback _onOpenWatch;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.demos;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: LiveGameCard(key: ValueKey(_game.id), snapshot: _game),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: _onOpenWatch,
              behavior: .opaque,
              child: Text(
                '${t.watchOpen} →',
                style: AppText.captionStrong.copyWith(color: Palette.yellow),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChatColumn extends StatelessWidget {
  const _ChatColumn({required this._game});

  final GameState _game;

  @override
  Widget build(BuildContext context) {
    final viewers = _game.viewers;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        // A null headcount means the frame did not carry one, which is not the
        // same as nobody watching — so there is no line rather than a zero.
        if (viewers != null) ...[
          _ViewerCount(viewers: viewers),
          const SizedBox(height: 10),
        ],
        FeaturedChat(gameId: _game.id!),
      ],
    );
  }
}

class _ViewerCount extends StatelessWidget {
  const _ViewerCount({required this._viewers});

  final int _viewers;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: .end,
      children: [
        const Icon(Icons.person_outline, size: 13, color: Palette.inkFaint),
        const SizedBox(width: 6),
        Text(
          context.t.landing.demos.watchViewers(
            count: formatCompactCount(_viewers),
          ),
          style: AppText.captionStrong.copyWith(color: Palette.inkDim),
        ),
      ],
    );
  }
}

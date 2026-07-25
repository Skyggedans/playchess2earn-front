import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/watch/domain/watch_filter.dart';

/// The Watch hub side rail: the biggest live prize pools on the board right now,
/// derived from the same public snapshot the grid uses (no separate backend —
/// "top earners today" from the mockup has no data source yet, so it is omitted
/// rather than faked).
class WatchRail extends StatelessWidget {
  const WatchRail({super.key, required this._games});

  final List<GameState> _games;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.rail;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.emoji_events_outlined,
                size: 16,
                color: Palette.yellow,
              ),
              const SizedBox(width: 8),
              Text(
                t.poolsTitle,
                style: AppText.menuTitle.copyWith(fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(t.poolsSub, style: AppText.captionFaint),
          const SizedBox(height: 12),
          for (final (index, game) in _games.indexed) ...[
            if (index > 0) const Divider(height: 1, color: Palette.line),
            _PoolRow(rank: index + 1, game: game, liveLabel: t.live),
          ],
        ],
      ),
    );
  }
}

class _PoolRow extends StatelessWidget {
  const _PoolRow({
    required this._rank,
    required this._game,
    required this._liveLabel,
  });

  final int _rank;
  final GameState _game;
  final String _liveLabel;

  @override
  Widget build(BuildContext context) {
    final variant = _game.lobbyGame?.variant;
    final white = _game.whitePlayerNickname ?? '—';
    final black = _game.blackPlayerNickname ?? '—';

    return GestureDetector(
      onTap: () => context.go('/${_game.id}'),
      behavior: .opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              child: Text('$_rank', style: AppText.statusLabel),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '$white vs $black',
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bodyBold.copyWith(fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: const BoxDecoration(
                          color: Palette.greenFill16,
                          borderRadius: BorderRadius.all(Radius.circular(4)),
                        ),
                        child: Text(
                          _liveLabel,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Palette.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    variant?.label(context) ?? '',
                    style: AppText.captionFaint,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            CoinAmount(
              amount: '${gamePool(_game)}',
              size: 12,
              style: AppText.captionStrong,
            ),
          ],
        ),
      ),
    );
  }
}

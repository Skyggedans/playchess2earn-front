import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/ring.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/matchmaking_limits.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/matchmaking_terms.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// "Searching for an opponent…" — waiting in the queue, with nothing staked yet.
class SearchingCard extends StatelessWidget {
  const SearchingCard({
    super.key,
    required this._criteria,
    required this._pool,
    required this._isBusy,
    required this._onCancel,
    this._countdown,
  });

  final MatchmakingCriteria _criteria;
  final MatchmakingPoolStats? _pool;
  final bool _isBusy;
  final VoidCallback _onCancel;

  /// Runs from 0 to 1 over [matchmakingSearchLimit], the time the search has
  /// to find somebody; null draws no countdown.
  final Animation<double>? _countdown;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.matchmaking.searching;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: SurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 34),
        child: Column(
          mainAxisSize: .min,
          spacing: 14,
          children: [
            const SearchRing(),
            Text(
              l10n.title,
              style: AppText.h3.copyWith(fontSize: 26),
              textAlign: .center,
            ),
            MatchmakingTerms(criteria: _criteria),
            Row(
              mainAxisSize: .min,
              spacing: 8,
              children: [
                Text(l10n.stake, style: AppText.bodyDim),
                CoinAmount(
                  amount: formatMoneyNoTrailingZeroes(_criteria.bet),
                  size: 16,
                  style: AppText.bodyStrong.copyWith(fontSize: 16),
                ),
              ],
            ),
            _PoolLine(pool: _pool),
            if (_countdown case final countdown?)
              _TimeLeft(countdown: countdown),
            GhostButton(
              expand: true,
              onPressed: _isBusy ? null : _onCancel,
              child: Text(l10n.cancel),
            ),
          ],
        ),
      ),
    );
  }
}

/// The mockup's slowly spinning gold arc with a pawn at its centre.
class SearchRing extends HookWidget {
  const SearchRing({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useAnimationController(
      duration: const Duration(milliseconds: 1400),
    );

    useEffect(() {
      controller.repeat();

      return null;
    }, [controller]);

    return SizedBox(
      width: 92,
      height: 92,
      child: Stack(
        alignment: .center,
        children: [
          RotationTransition(
            turns: controller,
            child: const Ring(
              pct: 0.72,
              color: Palette.yellow,
              label: '',
              size: 92,
              stroke: 7,
            ),
          ),
          const PieceMark(role: .pawn, size: 34),
        ],
      ),
    );
  }
}

/// "N searching at this stake · avg wait 12s".
///
/// The average is omitted until the pool has actually paired somebody: a player
/// times their patience by that number, so inventing one is worse than leaving
/// it out.
class _PoolLine extends StatelessWidget {
  const _PoolLine({required this._pool});

  final MatchmakingPoolStats? _pool;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.matchmaking.searching;
    final pool = _pool;

    if (pool == null) {
      return const SizedBox.shrink();
    }

    // The seeker is in the pool themselves, so "1 searching" means nobody else.
    final others = pool.searching - 1;
    final wait = pool.averageWait;

    final text = switch ((others, wait)) {
      (final count, _) when count <= 0 => l10n.poolAlone,
      (final count, final Duration w) => l10n.poolBoth(
        count: count,
        wait: w.inSeconds,
      ),
      (final count, _) => l10n.poolCountOnly(count: count),
    };

    return Text(text, style: AppText.captionFaint, textAlign: .center);
  }
}

/// "Gives up in 0:42" — what is left of [matchmakingSearchLimit], so the
/// minute a search is called off at comes as no surprise (EG-764).
class _TimeLeft extends StatelessWidget {
  const _TimeLeft({required this._countdown});

  final Animation<double> _countdown;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.matchmaking.searching;

    return AnimatedBuilder(
      animation: _countdown,
      builder: (context, _) {
        final limit = matchmakingSearchLimit.inMilliseconds;
        final left = limit * (1 - _countdown.value);
        final seconds = (left / 1000).ceil();
        final minutes = seconds ~/ 60;
        final rest = (seconds % 60).toString().padLeft(2, '0');

        return Text(
          l10n.timeLeft(time: '$minutes:$rest'),
          style: AppText.captionFaint,
          textAlign: .center,
        );
      },
    );
  }
}

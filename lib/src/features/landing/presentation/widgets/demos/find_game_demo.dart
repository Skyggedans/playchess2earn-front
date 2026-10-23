import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/demos/demo_frame.dart';
import 'package:playchess2earn/src/features/running_games/integration/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';

/// The stakes the demo offers, in USDT.
const List<int> _stakes = [5, 10, 25, 50];

/// Long enough to read as work, short enough that nobody sits through a wait
/// the demo is not actually spending on anything.
const Duration _searchDelay = Duration(milliseconds: 900);

enum _FindPhase { idle, searching, done }

/// A live board, and the stake it is actually being played for.
typedef _StakeMatch = ({GameState game, int stake});

/// Pick a stake and meet a real board being played for it.
///
/// A guest cannot be matched — there is nobody to escrow against — so the demo
/// does not pretend to matchmake. It scans the public live feed and shows the
/// board closest to the chosen stake, and the copy says which of the two things
/// happened: an exact match, or the nearest one.
class FindGameDemo extends HookConsumerWidget {
  const FindGameDemo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.landing.demos;
    final stake = useState<int>(10);
    final phase = useState(_FindPhase.idle);

    // The cleanup is what keeps a cancelled search — or an unmounted demo, or a
    // stake changed mid-search — from landing on a dead widget later.
    useEffect(() {
      if (phase.value != _FindPhase.searching) return null;

      final timer = Timer(_searchDelay, () => phase.value = _FindPhase.done);

      return timer.cancel;
    }, [phase.value, stake.value]);

    final feed = _closestLiveGame(ref, stake.value);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (phase.value == _FindPhase.idle) ...[
          Text(t.findStakeLabel, style: AppText.label),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final amount in _stakes)
                AppFilterChip(
                  label: '$amount',
                  selected: stake.value == amount,
                  onTap: () => stake.value = amount,
                ),
            ],
          ),
          const SizedBox(height: 16),
          GoldButton(
            expand: true,
            onPressed: () => phase.value = _FindPhase.searching,
            child: Text(t.findSearchBtn),
          ),
        ] else if (phase.value == _FindPhase.searching) ...[
          _SearchingRow(label: t.findSearching(stake: stake.value)),
          const SizedBox(height: 16),
          GhostButton(
            expand: true,
            onPressed: () => phase.value = _FindPhase.idle,
            child: Text(t.findCancel),
          ),
        ]
        // A feed that failed, and one that has not answered yet, are not a
        // platform with no boards on it — the scan has to say which it is
        // rather than report an empty live feed three times over.
        else if (feed.hasError)
          const DemoFeedError()
        else if (!feed.hasValue)
          const DemoFeedConnecting()
        else if (feed.value case final match?) ...[
          Text(
            match.stake == stake.value
                ? t.findResultLead(stake: match.stake)
                : t.findResultNearest(
                    wanted: stake.value,
                    nearest: match.stake,
                  ),
            style: AppText.caption,
          ),
          const SizedBox(height: 12),
          LiveGameCard(key: ValueKey(match.game.id), snapshot: match.game),
          const SizedBox(height: 16),
          GhostButton(
            expand: true,
            onPressed: () => phase.value = _FindPhase.idle,
            child: Text(t.findAgain),
          ),
        ] else
          EmptyState(
            title: t.findNoLiveTitle,
            subtitle: t.findNoLive,
            icon: Icons.search_off,
            action: GhostButton(
              onPressed: () => phase.value = _FindPhase.idle,
              child: Text(t.findRetry),
            ),
          ),
      ],
    );
  }
}

class _SearchingRow extends StatelessWidget {
  const _SearchingRow({required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        mainAxisAlignment: .center,
        children: [
          const Icon(Icons.search, size: 18, color: Palette.yellow),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              _label,
              style: AppText.caption,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

/// The live board whose stake is nearest [wanted] — null once the feed has
/// answered with no board to offer, and still loading or failed while that is
/// what the feed is.
///
/// The three states are kept apart on purpose; see [topLiveGame] for why.
///
/// Stake per board is read the same way [LiveGameCard] reads it, so the number
/// the copy names is the number the card shows. Ties keep the earlier board:
/// the feed arrives most-interesting-first, and a strict comparison preserves
/// that order.
AsyncValue<_StakeMatch?> _closestLiveGame(WidgetRef ref, int wanted) {
  return ref.watch(liveGamesProvider).whenData((live) {
    final candidates = live.where(
      (g) => g.id != null && g.fen != null && g.lobbyGame != null,
    );

    return candidates.fold<_StakeMatch?>(null, (best, game) {
      final stake = moneyToDouble(game.lobbyGame!.bet).round();

      if (best == null) return (game: game, stake: stake);

      final isCloser = (stake - wanted).abs() < (best.stake - wanted).abs();

      return isCloser ? (game: game, stake: stake) : best;
    });
  });
}

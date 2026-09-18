import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/running_games/integration/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';

/// The lobby's window onto the boards running right now.
///
/// Nothing here is tournament data: it is the same platform-wide live feed the
/// Watch hub shows, on the same public STOMP topics, which is why a guest sees
/// it too. One board at a time with a dot pager, as in the mockup — the card
/// itself is [LiveGameCard], so the clocks, the players and the position stay
/// in step with the hub rather than drifting into a second implementation.
class LiveTranslationsBlock extends HookConsumerWidget {
  const LiveTranslationsBlock({super.key});

  /// How many boards the pager offers. The feed carries up to thirty; three is
  /// what the mockup draws, and past that the dots stop being a control.
  static const _boards = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.live;
    final games = ref.watch(liveGamesProvider).value;
    final pulse = ref.watch(watchPulseProvider).value;
    final shown = games?.take(_boards).toList() ?? const [];
    final index = useState(0);

    // The feed reshuffles every five seconds, so a page that was valid a moment
    // ago can be past the end now.
    final current = shown.isEmpty
        ? null
        : shown[index.value.clamp(0, shown.length - 1)];

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Text(t.title, style: AppText.h3),
                    if (pulse != null)
                      Text(
                        t.playingNow(count: formatCompactCount(pulse.boards)),
                        style: AppText.captionFaint,
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: t.all,
                onPressed: () => const WatchRoute().go(context),
                icon: const Icon(Icons.arrow_forward_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (current == null)
            EmptyState.line(t.empty)
          else
            LiveGameCard(
              key: ValueKey(current.id),
              snapshot: current,
              density: .grid,
            ),
          if (shown.length > 1) ...[
            const SizedBox(height: 10),
            _Dots(
              count: shown.length,
              current: index.value.clamp(0, shown.length - 1),
              onSelect: (value) => index.value = value,
            ),
          ],
        ],
      ),
    );
  }
}

/// `lt-foot` — a previous arrow, one dot per board, a next arrow.
class _Dots extends StatelessWidget {
  const _Dots({
    required this._count,
    required this._current,
    required this._onSelect,
  });

  final int _count;
  final int _current;
  final ValueChanged<int> _onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: .center,
      children: [
        IconButton(
          onPressed: _current > 0 ? () => _onSelect(_current - 1) : null,
          icon: const Icon(Icons.chevron_left_rounded, size: 20),
        ),
        for (final index in Iterable<int>.generate(_count))
          GestureDetector(
            onTap: () => _onSelect(index),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: .circle,
                  color: index == _current ? Palette.yellow : Palette.line,
                ),
              ),
            ),
          ),
        IconButton(
          onPressed: _current < _count - 1
              ? () => _onSelect(_current + 1)
              : null,
          icon: const Icon(Icons.chevron_right_rounded, size: 20),
        ),
      ],
    );
  }
}

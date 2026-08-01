import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';

/// The "3 · 2 · 1 · GO" a matched session opens with.
///
/// Both clients count down from the same server stamp rather than from a local
/// timer, so neither can start early — and a move before it is refused by the
/// server anyway.
class PuzzleCountdownVeil extends HookWidget {
  const PuzzleCountdownVeil({super.key, required this._session});

  final PuzzleSession _session;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles;
    final skew = useMemoized(
      () => DateTime.now().difference(_session.serverNow),
      [_session.serverNow],
    );

    final left = useState(_session.untilStart);

    useEffect(() {
      final starts = _session.startsAt;

      if (starts == null) return null;

      final timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        final remaining = starts.difference(DateTime.now().subtract(skew));

        left.value = remaining.isNegative ? Duration.zero : remaining;
      });

      return timer.cancel;
    }, [_session.startsAt, skew]);

    final seconds = (left.value.inMilliseconds / 1000).ceil();

    return ColoredBox(
      color: Palette.overlayScrim,
      child: Center(
        child: Column(
          mainAxisSize: .min,
          children: [
            Text(
              _modeName(context, _session.mode),
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
            const SizedBox(height: 10),
            Text(
              seconds > 0 ? '$seconds' : t.solve.go,
              style: AppText.display.copyWith(fontSize: 72),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisSize: .min,
              children: [
                Text('${t.solve.pot} ', style: AppText.bodyDim),
                CoinAmount(
                  amount: puzzleAmount(_session.pot),
                  size: 15,
                  color: Palette.yellow,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _modeName(BuildContext context, PuzzleMode mode) {
    final t = context.t.puzzles.modes;

    return switch (mode) {
      .free => t.free.name,
      .rush => t.rush.name,
      .duel => t.duel.name,
      .race => t.race.name,
      .tournament => t.tournament.name,
      .unknown => '',
    };
  }
}

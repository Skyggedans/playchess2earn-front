import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_clock.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_hearts.dart';

/// The ceiling on the combo bonus: the back's `PuzzleProperties.maxComboBonus`,
/// which no deployment overrides. The mockup caps it at the same 4.
const int puzzleMaxComboBonus = 4;

/// The Rush side panel: clock, lives, score, and the cash-out.
///
/// Every number here is the server's. The clock is interpolated locally, and
/// even that counts down from the deadline the server stamped rather than from
/// a duration the client started; the combo multiplier is worked out from the
/// server's streak and the bonus ceiling above.
class RushRail extends StatelessWidget {
  const RushRail({
    super.key,
    required this._session,
    required this._isBusy,
    required this._onCashOut,
  });

  final PuzzleSession _session;
  final bool _isBusy;
  final VoidCallback _onCashOut;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails.rush;
    final you = _session.you;
    final target = _session.targetSolves ?? 0;
    final solved = you?.solved ?? 0;
    final combo = you?.combo ?? 0;
    // What the next solve is scored at: the server's
    // `1 + min(combo, maxComboBonus)`, not the length of the streak.
    final comboMultiplier = 1 + min(combo, puzzleMaxComboBonus);
    final isTargetHit = target > 0 && solved >= target;
    final progress = target == 0 ? 0.0 : (solved / target).clamp(0.0, 1.0);
    final accent = _session.mode.accent;
    final stake = _session.stake;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        SurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: PuzzleClock(
                  deadlineAt: _session.deadlineAt,
                  serverNow: _session.serverNow,
                ),
              ),
              PuzzleHearts(
                remaining: (_session.maxMisses ?? 0) - (you?.misses ?? 0),
                total: _session.maxMisses ?? 0,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(
                '${you?.score ?? 0}',
                style: AppText.display.copyWith(fontSize: 34, color: accent),
              ),
              const SizedBox(height: 2),
              Text(
                '${t.points} · ${t.solvedCount(count: solved)}',
                style: AppText.caption,
              ),
              if (combo > 1) ...[
                const SizedBox(height: 10),
                Pill(child: Text('🔥 ${t.combo(count: comboMultiplier)}')),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              Text(t.target(count: target), style: AppText.bodyBold),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: AppRadii.brSm,
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: Palette.navy1,
                  valueColor: AlwaysStoppedAnimation(
                    isTargetHit ? Palette.green : accent,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (isTargetHit)
                Text(
                  t.targetHit,
                  style: AppText.caption.copyWith(color: Palette.green),
                )
              else
                // A Wrap, so the multiple drops to the next line on a narrow
                // rail rather than overflowing it.
                Wrap(
                  crossAxisAlignment: .center,
                  runSpacing: 4,
                  children: [
                    Text('${t.targetPending} ', style: AppText.caption),
                    CoinAmount(
                      amount: puzzleAmount(_session.pot),
                      size: 12,
                      color: Palette.yellow,
                    ),
                    // `(cfg.pot/stake).toFixed(1)+'×'` — the multiple is the bet.
                    if (stake > 0) ...[
                      const SizedBox(width: 4),
                      Text(
                        t.multiplier(
                          value: (_session.pot / stake).toStringAsFixed(1),
                        ),
                        style: AppText.caption,
                      ),
                    ],
                  ],
                ),
              const SizedBox(height: 14),
              // Enabled only at the target: cashing out early would turn a bet
              // against a target into a bet with no downside. The server refuses
              // it too — this is only so the button does not lie.
              GoldButton(
                expand: true,
                onPressed: isTargetHit && !_isBusy ? _onCashOut : null,
                child: Row(
                  mainAxisSize: .min,
                  children: [
                    Text('${t.cashOut} '),
                    CoinAmount(amount: puzzleAmount(_session.pot), size: 14),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

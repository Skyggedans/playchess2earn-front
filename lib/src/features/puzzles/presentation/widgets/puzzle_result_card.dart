import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The payout screen. A free session has no payout box at all — there is no
/// money to report, and showing a zero would read as a loss.
///
/// A refunded staked session — a table that never started, or a duel nobody
/// solved — is neither: the whole stake went back, so it reads in gold with
/// the amount returned, the way the game's aborted card does
/// (`flow-results.jsx`, `aborted`).
class PuzzleResultCard extends StatelessWidget {
  const PuzzleResultCard({
    super.key,
    required this._session,
    required this._onPlayAgain,
  });

  static const cardKey = ValueKey('puzzleResultCard');

  /// `.result-card.win` — `rgba(56,204,93,.4)`.
  static const winBorder = Palette.greenBorderStrong;

  /// `.result-card` — `width: min(460px, 94vw)`.
  static const maxWidth = 460.0;

  final PuzzleSession _session;
  final VoidCallback _onPlayAgain;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.result;
    final you = _session.you;
    final isPaid = _session.stake > 0;
    final isWin = you?.outcome.isPaying ?? false;
    final isRefunded = isPaid && you?.outcome == .refunded;
    final net = (you?.payout ?? 0) - (isPaid ? _session.stake : 0);

    final accent = isRefunded
        ? Palette.yellow
        : (isWin ? Palette.green : Palette.red);

    // `.result-glyph` — ♛ for a win, ♝ for a loss (`result.jsx:11`), drawn
    // as vector pieces so they keep their colour where the glyph would land
    // in an emoji font. A refund is neither, and keeps its replay mark.
    final Widget glyph = isRefunded
        ? Icon(Icons.replay_rounded, size: 52, color: accent)
        : PieceMark(role: isWin ? .queen : .bishop, size: 64, color: accent);

    final title = isPaid
        ? (isRefunded ? t.refundedTitle : (isWin ? t.win : t.loss))
        : (isWin ? t.freeWin : t.freeLoss);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(
          width: double.infinity,
          child: SurfaceCard(
            key: cardKey,
            padding: const EdgeInsets.all(28),
            borderColor: isWin && !isRefunded ? winBorder : null,
            child: _ResultBody(
              glyph: glyph,
              session: _session,
              title: title,
              accent: accent,
              isPaid: isPaid,
              isWin: isWin,
              isRefunded: isRefunded,
              net: net,
              onPlayAgain: _onPlayAgain,
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultBody extends StatelessWidget {
  const _ResultBody({
    required this.glyph,
    required this.session,
    required this.title,
    required this.accent,
    required this.isPaid,
    required this.isWin,
    required this.isRefunded,
    required this.net,
    required this.onPlayAgain,
  });

  final Widget glyph;
  final PuzzleSession session;
  final String title;
  final Color accent;
  final bool isPaid;
  final bool isWin;
  final bool isRefunded;
  final double net;
  final VoidCallback onPlayAgain;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.result;
    final you = session.you;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .center,
      children: [
        glyph,
        const SizedBox(height: 14),
        // `.result-mode` — which arena this was, in its own accent.
        PuzzleModeLabel(mode: session.mode),
        const SizedBox(height: 8),
        Text(
          title,
          style: AppText.display.copyWith(fontSize: 30),
          textAlign: .center,
        ),
        if (isPaid) ...[
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            decoration: BoxDecoration(
              color: Palette.navy1,
              borderRadius: AppRadii.brLg,
              border: Border.all(color: Palette.line),
            ),
            child: isRefunded
                // `.result-refund` — no signed figure: nothing was won or
                // lost, and the amount returned is the stake line's.
                ? Text(
                    t.refund,
                    style: AppText.display.copyWith(
                      fontSize: 26,
                      color: accent,
                    ),
                  )
                : Row(
                    mainAxisSize: .min,
                    children: [
                      Text(
                        net < 0 ? '−' : '+',
                        style: AppText.display.copyWith(
                          fontSize: 32,
                          color: accent,
                        ),
                      ),
                      CoinAmount(
                        amount: puzzleAmount(net),
                        size: 24,
                        color: accent,
                        style: AppText.display.copyWith(
                          fontSize: 32,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 8),
          if (isRefunded)
            _RefundLine(stake: session.stake)
          else
            _StakeLine(
              isWin: isWin,
              payout: you?.payout ?? 0,
              stake: session.stake,
            ),
        ],
        const SizedBox(height: 20),
        Wrap(
          spacing: 28,
          runSpacing: 12,
          alignment: .center,
          children: [
            if (you?.place != null)
              _ResultStat(
                label: t.placed,
                value: '${you!.place}',
                field: session.players.length,
              ),
            _ResultStat(label: t.solved, value: '${you?.solved ?? 0}'),
            _ResultStat(label: t.points, value: '${you?.score ?? 0}'),
          ],
        ),
        const SizedBox(height: 24),
        // No in-app "Back to lobby" beside it, though `result.jsx` draws
        // one: back is the browser button and the AppBar arrow.
        GoldButton(onPressed: onPlayAgain, child: Text(t.playAgain)),
      ],
    );
  }
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({required this.label, required this.value, this.field});

  final String label;
  final String value;

  /// How many played, beside a place — "2/6" says more than "2".
  final int? field;

  @override
  Widget build(BuildContext context) {
    final style = AppText.display.copyWith(fontSize: 26);

    return Column(
      mainAxisSize: .min,
      children: [
        Text.rich(
          TextSpan(
            text: value,
            style: style,
            children: [
              if (field != null)
                TextSpan(
                  text: '/$field',
                  style: AppText.bodyDim.copyWith(fontSize: 14),
                ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppText.caption),
      ],
    );
  }
}

/// `pot · stake` under a win, `stake lost` under a loss — what the net figure
/// above it is made of.
class _StakeLine extends StatelessWidget {
  const _StakeLine({
    required this.isWin,
    required this.payout,
    required this.stake,
  });

  final bool isWin;
  final double payout;
  final double stake;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.result;

    return Wrap(
      crossAxisAlignment: .center,
      spacing: 5,
      children: [
        if (isWin) ...[
          Text(t.payout, style: AppText.caption),
          CoinAmount(amount: puzzleAmount(payout), size: 12),
          Text('·', style: AppText.caption),
        ],
        Text(t.stake, style: AppText.caption),
        CoinAmount(amount: puzzleAmount(stake), size: 12),
        if (!isWin) Text(t.lost, style: AppText.caption),
      ],
    );
  }
}

/// `stake X refunded to your balance` under a refund — the whole stake, since
/// the server returns it untouched whichever way the session failed to play.
class _RefundLine extends StatelessWidget {
  const _RefundLine({required this.stake});

  final double stake;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.result;

    return Wrap(
      crossAxisAlignment: .center,
      spacing: 5,
      children: [
        Text(t.stake, style: AppText.caption),
        CoinAmount(amount: puzzleAmount(stake), size: 12),
        Text(t.refundedToBalance, style: AppText.caption),
      ],
    );
  }
}

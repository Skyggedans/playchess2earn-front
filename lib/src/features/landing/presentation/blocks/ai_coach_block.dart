import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// The move the example review flags, and the engine's better one.
const String _played = '32. Rf4??';
const String _best = 'Kxd7';

/// The example position once the engine's move is on the board: White's king
/// has taken the knight Black left loose on d7 (before it,
/// `6k1/3n2pp/4K3/8/8/8/1r4PP/5R2 w - - 0 32`).
const String _bestFen = '6k1/3K2pp/8/8/8/8/1r4PP/5R2 b - - 0 32';

/// "Every finished game, reviewed by AI." (EG-816) — the review every finished
/// game gets: a summary, the engine's better moves on the board and a coach to
/// ask about any move, in the reader's language.
///
/// The illustration is a still composition of the real board and a review row
/// rather than a call to the coach: a guest has no game to review, and a
/// landing must not spend a model call on every visit.
class AiCoachBlock extends StatelessWidget {
  const AiCoachBlock({super.key, required this._onStart});

  final VoidCallback _onStart;

  @override
  Widget build(BuildContext context) {
    return LandingSection(
      deep: true,
      child: AdaptiveArea(
        at: Breakpoints.desktop,
        narrow: (_) => Column(
          crossAxisAlignment: .stretch,
          children: [
            _CoachCopy(onStart: _onStart),
            const SizedBox(height: 40),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: const _ReviewMock(),
              ),
            ),
          ],
        ),
        wide: (_) => Row(
          crossAxisAlignment: .center,
          children: [
            Expanded(child: _CoachCopy(onStart: _onStart)),
            const SizedBox(width: 56),
            const SizedBox(width: 420, child: _ReviewMock()),
          ],
        ),
      ),
    );
  }
}

class _CoachCopy extends StatelessWidget {
  const _CoachCopy({required this._onStart});

  final VoidCallback _onStart;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.aiCoach;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        SectionHead(
          eyebrow: t.eyebrow,
          title: [
            TextSpan(text: t.titleLead),
            goldSpan(t.titleAccent),
          ],
          lede: t.lede,
        ),
        const SizedBox(height: 32),
        _CoachPoint(
          icon: Icons.notes_rounded,
          title: t.summaryTitle,
          body: t.summaryBody,
        ),
        const SizedBox(height: 20),
        _CoachPoint(
          icon: Icons.lightbulb_outline_rounded,
          title: t.bestTitle,
          body: t.bestBody,
        ),
        const SizedBox(height: 20),
        _CoachPoint(
          icon: Icons.forum_outlined,
          title: t.askTitle,
          body: t.askBody,
        ),
        const SizedBox(height: 32),
        GoldButton(onPressed: _onStart, child: Text(t.cta)),
      ],
    );
  }
}

class _CoachPoint extends StatelessWidget {
  const _CoachPoint({
    required this._icon,
    required this._title,
    required this._body,
  });

  final IconData _icon;
  final String _title;
  final String _body;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: .start,
      children: [
        GlyphBadge(
          icon: _icon,
          boxSize: 42,
          iconSize: 21,
          background: Palette.yellowFill14,
          radius: const BorderRadius.all(Radius.circular(12)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(_title, style: AppText.h3.copyWith(fontSize: 17)),
              const SizedBox(height: 6),
              Text(_body, style: AppText.bodyDim.copyWith(height: 1.55)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The example review: the board with the engine's move on it, the row that
/// flags the move played, and one exchange with the coach about it.
class _ReviewMock extends StatelessWidget {
  const _ReviewMock();

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.aiCoach;

    return SurfaceCard(
      radius: const BorderRadius.all(Radius.circular(16)),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_outlined,
                size: 16,
                color: Palette.yellow,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(t.mockTitle, style: AppText.bodyStrong)),
              Flexible(
                child: Text(
                  t.mockSubtitle,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: AppText.captionStrong.copyWith(color: Palette.inkDim),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 1,
            child: RawBoard(
              gameState: GameState(
                receivedAt: DateTime.fromMillisecondsSinceEpoch(0),
                fen: _bestFen,
                lastMove: const Move(
                  from: 'e6',
                  to: 'd7',
                  uci: 'e6d7',
                  san: _best,
                ),
                isSpectator: true,
              ),
              isPreview: true,
            ),
          ),
          const SizedBox(height: 12),
          _FlaggedMoveRow(
            played: _played,
            verdict: t.mockVerdict(best: _best),
          ),
          const SizedBox(height: 12),
          _Bubble(text: t.mockQuestion(best: _best), isFromPlayer: true),
          const SizedBox(height: 8),
          _Bubble(
            label: t.mockCoach,
            text: t.mockAnswer(best: _best, played: 'Rf4'),
            isFromPlayer: false,
          ),
          const SizedBox(height: 12),
          Text(t.mockNote, style: AppText.captionFaint),
        ],
      ),
    );
  }
}

/// "32. Rf4??  Blunder. Kxd7 was best." — one row of the review's move list.
class _FlaggedMoveRow extends StatelessWidget {
  const _FlaggedMoveRow({required this._played, required this._verdict});

  final String _played;
  final String _verdict;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Palette.redFill12,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.redBorder),
      ),
      child: Row(
        spacing: 10,
        children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: Palette.red),
          // Chess notation reads left to right in every language.
          Directionality(
            textDirection: .ltr,
            child: Text(_played, style: AppText.bodyBold),
          ),
          Expanded(
            child: Text(
              _verdict,
              style: AppText.captionStrong.copyWith(color: Palette.redSoft),
            ),
          ),
        ],
      ),
    );
  }
}

/// One message of the exchange with the coach: the player's question sits at
/// the end of the row, the coach's answer at the start under its name.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this._text,
    required this._isFromPlayer,
    this._label,
  });

  final String _text;
  final bool _isFromPlayer;
  final String? _label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: _isFromPlayer
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: _isFromPlayer ? Palette.yellowFill12 : Palette.navy3,
            borderRadius: AppRadii.brMd,
            border: Border.all(
              color: _isFromPlayer ? Palette.lineStrong : Palette.line,
            ),
          ),
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              if (_label case final label?) ...[
                Row(
                  mainAxisSize: .min,
                  spacing: 6,
                  children: [
                    const Icon(
                      Icons.auto_awesome_outlined,
                      size: 13,
                      color: Palette.yellow,
                    ),
                    Text(
                      label,
                      style: AppText.label.copyWith(color: Palette.yellow),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
              ],
              Text(_text, style: AppText.caption.copyWith(height: 1.5)),
            ],
          ),
        ),
      ),
    );
  }
}

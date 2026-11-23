import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/domain/coach_moves.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';

/// The coach's prose, with every move of the game it names a link that takes
/// the board there.
class CoachText extends StatelessWidget {
  const CoachText({
    super.key,
    required this._text,
    required this._moves,
    required this._onSeek,
    this._style,
  });

  final String _text;
  final List<MoveAnalysis> _moves;
  final ValueChanged<int> _onSeek;
  final TextStyle? _style;

  @override
  Widget build(BuildContext context) {
    final style = _style ?? AppText.body.copyWith(fontSize: 13.5, height: 1.45);
    final pieces = coachTextPieces(_text, _moves);

    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (final piece in pieces)
            if (piece.ply case final ply?)
              WidgetSpan(
                alignment: .baseline,
                baseline: .alphabetic,
                child: _MoveLink(
                  text: piece.text,
                  style: style,
                  onTap: () => _onSeek(ply),
                ),
              )
            else
              TextSpan(text: piece.text),
        ],
      ),
    );
  }
}

class _MoveLink extends StatelessWidget {
  const _MoveLink({
    required this._text,
    required this._style,
    required this._onTap,
  });

  final String _text;
  final TextStyle _style;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.t.analysis.coach.showMove(move: _text),
      excludeSemantics: true,
      onTap: _onTap,
      child: InkWell(
        borderRadius: AppRadii.brSm,
        mouseCursor: SystemMouseCursors.click,
        onTap: _onTap,
        child: Text(
          _text,
          style: _style.copyWith(
            color: Palette.yellow,
            fontWeight: FontWeight.w700,
            decoration: TextDecoration.underline,
            decorationColor: Palette.yellow,
          ),
        ),
      ),
    );
  }
}

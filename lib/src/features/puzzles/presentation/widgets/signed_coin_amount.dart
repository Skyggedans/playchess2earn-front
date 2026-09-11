import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';

/// A money figure on the puzzle hub with the sign the server gave it.
///
/// The hub draws three of these — the week in the hero, the lifetime net in
/// the stats tile, the column on the leaderboard — and every one used to take
/// `abs()` and paint the result in green or gold, with the hero adding a
/// literal `+` for good measure. A week in the red is a figure the server can
/// legitimately return, and on a page that takes deposits a loss that reads
/// as a gain is the one thing the number must never do. So the sign is not
/// the caller's to choose: a negative amount gets a `−` and [Palette.red] on
/// both the glyph and the digits whatever [color] was asked for, and only a
/// non-negative one is drawn in the caller's colour — with a `+` when
/// [showPlus] says so. Zero is not a loss, so it keeps the hero's `+0`.
///
/// [puzzleAmount] stays the digits formatter; this widget owns the sign.
class SignedCoinAmount extends StatelessWidget {
  const SignedCoinAmount({
    super.key,
    required this._amount,
    required this._size,
    required this._color,
    this._style,
    this._showPlus = false,
  });

  final double _amount;
  final double _size;
  final Color _color;
  final TextStyle? _style;
  final bool _showPlus;

  @override
  Widget build(BuildContext context) {
    final isLoss = _amount < 0;
    final color = isLoss ? Palette.red : _color;
    final style = (_style ?? coinAmountStyle).copyWith(color: color);
    final sign = isLoss ? '−' : (_showPlus ? '+' : null);

    return Row(
      mainAxisSize: .min,
      children: [
        if (sign != null) Text(sign, style: style),
        // The sign is one glyph and stays; the amount is the half that yields,
        // as it already does inside [CoinAmount] — but only if this row lets
        // it, or a stats tile on a small phone overflows where it used to
        // ellipsise.
        Flexible(
          child: CoinAmount(
            amount: puzzleAmount(_amount),
            size: _size,
            color: color,
            style: style,
          ),
        ),
      ],
    );
  }
}

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/settings/domain/enums/settings_enums.dart';

/// [over] painted on [base], as the board paints a highlight on a square.
Color _blend(Color over, Color base) => Color.alphaBlend(over, base);

/// How far apart two colours are, 0 (the same) to ~441 (black against white).
double _distance(Color a, Color b) {
  final red = (a.r - b.r) * 255;
  final green = (a.g - b.g) * 255;
  final blue = (a.b - b.b) * 255;

  return math.sqrt(red * red + green * green + blue * blue);
}

/// EG-733: the square a piece came from and went to, and the dots on the
/// squares a picked-up piece may go to, are how a move is read at a glance.
/// Each board theme brings its own colours for them, and a theme whose
/// highlight sat too close to its own squares would lose both without anything
/// failing. Checked on every theme the settings offer, on both square colours.
void main() {
  for (final theme in ChessBoardTheme.values) {
    final scheme = theme.colorScheme;
    final squares = {'light': scheme.lightSquare, 'dark': scheme.darkSquare};

    for (final MapEntry(key: name, value: square) in squares.entries) {
      test('${theme.name}: the last move stands out on a $name square', () {
        final highlight = scheme.lastMove.solidColor;

        expect(highlight, isNotNull);
        expect(
          _distance(_blend(highlight!, square), square),
          greaterThan(40),
          reason: 'the from and to squares would read as ordinary squares',
        );
      });

      test('${theme.name}: a legal-move dot shows on a $name square', () {
        expect(
          _distance(_blend(scheme.validMoves, square), square),
          greaterThan(18),
          reason: 'the dots would be lost in the square',
        );
      });
    }
  }
}

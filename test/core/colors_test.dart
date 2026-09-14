import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';

import 'contrast.dart';

/// The inks that read on a brand's accent, and the band that carries it.
///
/// They used to live with the sponsor feature; the lobby band and the event
/// hero paint the same accent now, so the rule for what reads on it has to be
/// one rule.
void main() {
  final lime = parseHexColor('#c9d645')!;

  group('onAccent', () {
    test('a light accent takes the navy ink', () {
      expect(onAccent(lime), Palette.navy0);
    });

    test('a dark accent takes the off-white ink', () {
      expect(onAccent(Palette.navy2), Palette.ink);
    });

    test('the dim variant is the same ink, softened', () {
      expect(onAccentDim(lime), Palette.navy0.withValues(alpha: 0.75));
      expect(onAccentDim(Palette.navy2), Palette.ink.withValues(alpha: 0.75));
    });
  });

  group('inkOn', () {
    // The house gold sits just under the luminance split, where the split
    // hands out an off-white letter that barely reads; contrast does not.
    for (final (label, background) in [
      ('a light lime', lime),
      ('the house gold', Palette.yellow),
      ('a mid blue', Palette.blue),
      ('a dark navy', Palette.navy2),
    ]) {
      test('picks whichever ink contrasts more on $label', () {
        final ink = inkOn(background);
        final other = ink == Palette.navy0 ? Palette.ink : Palette.navy0;

        expect(ink, anyOf(Palette.navy0, Palette.ink));
        expect(
          contrast(ink, background),
          greaterThanOrEqualTo(contrast(other, background)),
        );
      });
    }
  });

  group('brandBandGradient', () {
    test('paints the accent flat to the stop and the surface after it', () {
      final gradient = brandBandGradient(lime);

      expect(gradient.colors, [lime, lime, Palette.navy2]);
      expect(gradient.stops, [0, 0.63, 0.63]);
    });

    test('solid, the accent runs edge to edge', () {
      final gradient = brandBandGradient(lime, isSplit: false);

      expect(gradient.colors, [lime, lime, Palette.navy2]);
      expect(gradient.stops, [0, 1, 1]);
    });

    test('a band on a card takes a raised tail so the edge stays visible', () {
      final gradient = brandBandGradient(lime, surface: Palette.navy3);

      expect(gradient.colors.last, Palette.navy3);
    });
  });
}

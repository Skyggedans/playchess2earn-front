import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/piece_role.dart';
import 'package:playchess2earn/src/features/shared/presentation/widgets/piece_mark.dart';

/// U+2654–U+265F: the Unicode chess pieces. Drawing one as text is the bug this
/// suite guards — the range falls back to a colour-emoji font on Linux, Android
/// and Chrome, which renders a grey 3-D piece and ignores the gold tint.
final _pieceGlyphs = RegExp('[♔-♟]');

const _assets = {
  PieceRole.pawn: 'P',
  PieceRole.rook: 'R',
  PieceRole.knight: 'N',
  PieceRole.bishop: 'B',
  PieceRole.queen: 'Q',
  PieceRole.king: 'K',
};

SvgPicture _picture(WidgetTester tester) =>
    tester.widget<SvgPicture>(find.byType(SvgPicture));

String _assetName(WidgetTester tester) =>
    (_picture(tester).bytesLoader as SvgAssetLoader).assetName;

void main() {
  testWidgets('draws the bundled vector of the role it is given', (
    tester,
  ) async {
    for (final role in PieceRole.values) {
      await tester.pumpWidget(Center(child: PieceMark(role: role)));

      expect(_assetName(tester), 'assets/svg/${_assets[role]}.svg');
    }
  });

  testWidgets('tints the piece brand gold by default', (tester) async {
    await tester.pumpWidget(const Center(child: PieceMark(role: .pawn)));

    expect(
      _picture(tester).colorFilter,
      const ColorFilter.mode(Palette.yellow, BlendMode.srcIn),
    );
  });

  testWidgets('keeps one piece per seed and spreads different seeds', (
    tester,
  ) async {
    await tester.pumpWidget(
      Center(child: PieceMark.forSeed(seed: 'winged004')),
    );

    final first = _assetName(tester);

    await tester.pumpWidget(
      Center(child: PieceMark.forSeed(seed: 'winged004')),
    );

    expect(_assetName(tester), first);

    final seeded = <String>{};

    for (final seed in ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h']) {
      await tester.pumpWidget(Center(child: PieceMark.forSeed(seed: seed)));

      seeded.add(_assetName(tester));
    }

    expect(seeded.length, greaterThan(1));
  });

  test('no Unicode chess glyph is drawn anywhere in lib/', () {
    final offenders = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .expand(
          (file) => file.readAsLinesSync().indexed.map(
            (line) => (path: file.path, number: line.$1 + 1, text: line.$2),
          ),
        )
        // Prose may name a piece; only drawn glyphs are the bug.
        .where((line) => !line.text.trimLeft().startsWith('//'))
        .where((line) => _pieceGlyphs.hasMatch(line.text))
        .map((line) => '${line.path}:${line.number}')
        .toList();

    expect(
      offenders,
      isEmpty,
      reason: 'draw the piece with PieceMark instead of a Unicode glyph',
    );
  });
}

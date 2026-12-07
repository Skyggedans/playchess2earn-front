import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';

import '../../support/bundled_fonts.dart';

const LobbyRow _mine = (
  id: 'g1',
  name: 'Moykin',
  title: null,
  backerBadgeLabel: null,
  backerBadgeIcon: null,
  rating: 1726,
  reputation: 80,
  mode: .classic,
  tc: '3+2',
  stake: '0',
  rec: false,
  wait: 10,
  isOnline: true,
  lastSeen: null,
  mine: true,
  commission: 0,
  position: 1,
);

/// The board's width in the prod lobby on a 1530px browser window, beside the
/// create-game form: the width the screenshot behind EG-687 was taken at.
const _boardWidth = 840.0;

Future<void> _pump(WidgetTester tester, {double width = _boardWidth}) async {
  tester.view.physicalSize = Size(width, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: LobbyTable(
              rows: const [_mine],
              now: DateTime(2026, 11, 1, 12),
              flashedId: null,
              onJoin: (_) {},
              onBoost: (_) {},
              boostingId: null,
              onClearFilter: null,
              density: LobbyDensity.of(area: width, window: 1530),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

bool _isCut(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text)).didExceedMaxLines;

/// Measured in the product's own type: the placeholder face runs almost twice
/// as wide, and would cut text that fits.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('the mode reads whole at the prod lobby width', (tester) async {
    await _pump(tester);

    expect(_isCut(tester, 'Classic Chess'), isFalse);
  });

  testWidgets('a short nickname reads whole beside YOU and the rating', (
    tester,
  ) async {
    await _pump(tester);

    expect(_isCut(tester, 'Moykin'), isFalse);
  });

  for (final width in [720.0, _boardWidth]) {
    testWidgets('every column heading keeps one line, clear of the next, at '
        '${width.toInt()}px', (tester) async {
      // Narrowing reputation to make room for the mode broke its heading over
      // two lines at 720 — REPUTATIO / N — and at 840 it ran into MODE.
      await _pump(tester, width: width);

      final board = t.lobby.board;

      final headings = [
        board.colPlayer,
        board.colReputation,
        board.colMode,
        board.colAwaiting,
        board.colStake,
        board.colVideo,
      ].map((label) => find.text(label.toUpperCase())).toList();

      final oneLine = tester
          .renderObject<RenderParagraph>(headings[2])
          .size
          .height;

      for (final heading in headings) {
        expect(
          tester.renderObject<RenderParagraph>(heading).size.height,
          lessThan(oneLine * 1.5),
        );
      }

      for (final (index, right) in headings.indexed.skip(1)) {
        final left = headings[index - 1];

        expect(
          tester.getTopLeft(right).dx - tester.getTopRight(left).dx,
          greaterThanOrEqualTo(8),
        );
      }
    });
  }
}

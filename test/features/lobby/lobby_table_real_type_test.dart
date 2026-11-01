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

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(_boardWidth, 400);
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
              density: LobbyDensity.of(area: _boardWidth, window: 1530),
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
}

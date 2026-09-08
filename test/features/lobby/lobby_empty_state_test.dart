import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';

/// The wide table used to render a bare header when it had no rows — the empty
/// state existed only in the narrow card layout, and neither told the viewer
/// whether the lobby was empty or their own filter was.
Future<void> _pump(
  WidgetTester tester, {
  required VoidCallback? onClear,
}) async {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: LobbyTable(
              rows: const [],
              now: DateTime(2026, 8, 23, 12),
              flashedId: null,
              onJoin: (_) {},
              onBoost: () {},
              isBoostOpen: false,
              onClearFilter: onClear,
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  final board = t.lobby.board;

  testWidgets('an empty waiting list says so, and offers no filter reset', (
    tester,
  ) async {
    await _pump(tester, onClear: null);

    expect(find.text(board.noGames), findsOneWidget);
    expect(find.text(board.noMatch), findsNothing);
    expect(find.text(board.clearFilter), findsNothing);
  });

  testWidgets('a filter that hides every row is named as such and reversible', (
    tester,
  ) async {
    var didClear = false;

    await _pump(tester, onClear: () => didClear = true);

    expect(find.text(board.noMatch), findsOneWidget);
    expect(find.text(board.noGames), findsNothing);

    await tester.tap(find.text(board.clearFilter));
    await tester.pump();

    expect(didClear, isTrue);
  });
}

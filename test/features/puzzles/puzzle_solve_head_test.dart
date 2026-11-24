import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_solve_head.dart';

PuzzleSession _session(PuzzleMode mode, {double stake = 10}) => PuzzleSession(
  id: 'abc123',
  mode: mode,
  status: .running,
  stake: stake,
  pot: stake * 2,
  seats: 2,
  serverNow: DateTime(2026, 8),
  players: const [],
);

Future<void> _pump(WidgetTester tester, PuzzleSession session) async {
  tester.view.physicalSize = const Size(800, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: PuzzleSolveHead(session: session, onLeave: () {}),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets('the head names the mode the player knows, not the enum', (
    tester,
  ) async {
    await _pump(tester, _session(.rush));

    expect(find.text('Target Rush'), findsOneWidget);
    expect(find.text('RUSH'), findsNothing);
    expect(find.byIcon(Icons.local_fire_department_outlined), findsOneWidget);
  });

  testWidgets('a duel head carries the duel glyph and name', (tester) async {
    await _pump(tester, _session(.duel));

    expect(find.text('Puzzle Duel'), findsOneWidget);
    expect(find.byIcon(Icons.bolt_outlined), findsOneWidget);
  });

  testWidgets('a free puzzle is still called a free puzzle', (tester) async {
    await _pump(tester, _session(.free, stake: 0));

    expect(find.text('Free puzzle'), findsOneWidget);
  });
}

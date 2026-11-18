import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_matching_card.dart';

PuzzleSession _matching(PuzzleMode mode) => PuzzleSession(
  id: 'm1',
  mode: mode,
  status: .matching,
  stake: 10,
  pot: 20,
  seats: 2,
  serverNow: DateTime(2026, 8, 1, 10),
  players: const [],
);

Future<void> _pump(WidgetTester tester, PuzzleSession session) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: PuzzleMatchingCard(session: session, onLeave: () {}),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  for (final mode in [
    PuzzleMode.duel,
    PuzzleMode.race,
    PuzzleMode.tournament,
  ]) {
    testWidgets('the ${mode.name} spinner turns in the mode’s accent', (
      tester,
    ) async {
      await _pump(tester, _matching(mode));

      final spinner = find.byType(CircularProgressIndicator);
      final indicator = tester.widget<CircularProgressIndicator>(spinner);

      expect(indicator.color, mode.accent);
      expect(tester.getSize(spinner).width, greaterThan(30));
    });
  }
}

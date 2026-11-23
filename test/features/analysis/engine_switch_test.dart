// The "Local evaluation" switch in the engine panel's header read as a solid
// gold pill when on: the theme painted the thumb in the same gold as the
// selected track, so the knob vanished and the control did not look like a
// switch at all (EG-805).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_moves.dart';

import '../../support/quiet_coach.dart';

const _analysis = GameAnalysis(
  status: .ready,
  moves: [MoveAnalysis(ply: 1, side: .white, san: 'e4', uci: 'e2e4')],
);

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: quietCoachOverrides('g1'),
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: AnalysisMoves(
              gameId: 'g1',
              round: 1,
              analysis: _analysis,
              navigation: AnalysisNavigation(
                currentPly: null,
                onSeek: (_) {},
                onFirst: () {},
                onPrevious: () {},
                onNext: () {},
                onLast: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  test("every switch's thumb, on, stands out from its track", () {
    final theme = darkTheme.switchTheme;
    const on = {WidgetState.selected};

    final thumb = theme.thumbColor?.resolve(on);
    final track = theme.trackColor?.resolve(on);

    expect(thumb, isNotNull);
    expect(track, isNotNull);
    expect(thumb, isNot(track));
  });

  testWidgets('the engine switch, on, says so and shows its knob', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await _pump(tester);

    final engineSwitch = find.byType(Switch);

    expect(tester.widget<Switch>(engineSwitch).value, isTrue);
    expect(
      tester.getSemantics(engineSwitch),
      isSemantics(
        label: 'Local engine evaluation',
        hasToggledState: true,
        isToggled: true,
      ),
    );
    expect(find.byTooltip('Local engine evaluation: on'), findsOneWidget);

    // The colours the switch is painted with are the theme's, for its state.
    final theme = Theme.of(tester.element(engineSwitch)).switchTheme;
    const on = {WidgetState.selected};

    expect(theme.thumbColor?.resolve(on), isNot(theme.trackColor?.resolve(on)));

    await tester.tap(engineSwitch);
    await tester.pump();

    expect(
      tester.getSemantics(engineSwitch),
      isSemantics(
        label: 'Local engine evaluation',
        hasToggledState: true,
        isToggled: false,
      ),
    );
    expect(find.byTooltip('Local engine evaluation: off'), findsOneWidget);

    semantics.dispose();
  });
}

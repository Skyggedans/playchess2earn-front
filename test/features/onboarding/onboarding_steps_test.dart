import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/steps/step_fair_play.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/steps/step_start.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: 720, child: child),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  testWidgets('StepStart shows the three actions and routes on tap', (
    tester,
  ) async {
    var freeGame = 0;
    var explore = 0;

    await _pump(
      tester,
      StepStart(
        isBusy: false,
        onPuzzle: () {},
        onFreeGame: () => freeGame++,
        onDeposit: () {},
        onExplore: () => explore++,
      ),
    );

    expect(find.text('Solve a free puzzle'), findsOneWidget);
    expect(find.text('Play a free game'), findsOneWidget);
    expect(find.text('Make a deposit'), findsOneWidget);

    await tester.tap(find.text('Play a free game'));
    await tester.tap(find.textContaining('explore on my own'));

    expect(freeGame, 1);
    expect(explore, 1);
  });

  testWidgets('StepFairPlay toggles report camera/screen changes', (
    tester,
  ) async {
    bool? camera;
    bool? screen;

    await _pump(
      tester,
      StepFairPlay(
        recordCamera: false,
        recordScreen: false,
        onCameraChanged: (value) => camera = value,
        onScreenChanged: (value) => screen = value,
      ),
    );

    await tester.tap(find.text('Camera — Off'));
    await tester.tap(find.text('Screen — Off'));

    expect(camera, isTrue);
    expect(screen, isTrue);
  });
}

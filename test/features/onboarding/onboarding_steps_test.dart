import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/link_platform.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/steps/step_fair_play.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/steps/step_start.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/steps/step_strength.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/widgets/onb_head.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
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
    ),
  );

  await tester.pump();
}

void main() {
  testWidgets('OnbHead draws the gold pawn beside the wordmark', (
    tester,
  ) async {
    await _pump(
      tester,
      OnbHead(step: 0, total: 4, showSkip: true, onSkip: () {}),
    );

    expect(find.byType(BrandPawn), findsOneWidget);
    expect(find.textContaining('PlayChess'), findsOneWidget);
  });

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

  testWidgets('the fair-play step explains Off and Full and arms nothing', (
    tester,
  ) async {
    await _pump(
      tester,
      StepFairPlay(isShownToSpectators: false, onSpectatorsChanged: (_) {}),
    );

    expect(
      find.text('Recording — Off or Full, the creator decides'),
      findsOneWidget,
    );
    expect(find.text('Camera — Off'), findsNothing);
    expect(find.text('Screen — Off'), findsNothing);
  });

  testWidgets('the fair-play step reports the spectator switch', (
    tester,
  ) async {
    bool? isShown;

    await _pump(
      tester,
      StepFairPlay(
        isShownToSpectators: false,
        onSpectatorsChanged: (value) => isShown = value,
      ),
    );

    await tester.tap(find.text('Spectators can see me — Off'));

    expect(isShown, isTrue);
  });

  testWidgets(
    'StepStrength: a verified link with no importable rating keeps the cards '
    'active and shows an honest notice (not a fake "start at 0" chip)',
    (tester) async {
      var picks = 0;

      await _pump(
        tester,
        StepStrength(
          pickedLevel: null,
          onPick: (_) => picks++,
          linkedAccount: const LinkedAccount(
            platform: LinkPlatform.lichess,
            username: 'skyggedans80',
            verified: true,
          ),
          onLinked: (_) {},
        ),
      );

      expect(find.textContaining('too few rated games'), findsOneWidget);
      expect(find.textContaining("you'll start at"), findsNothing);

      // The self-assessment cards stay pickable when the import gave nothing.
      await tester.tap(find.text('Casual'));

      expect(picks, 1);
    },
  );

  testWidgets(
    'StepStrength: an importable rating shows the seed chip and dims the cards',
    (tester) async {
      var picks = 0;

      await _pump(
        tester,
        StepStrength(
          pickedLevel: null,
          onPick: (_) => picks++,
          linkedAccount: const LinkedAccount(
            platform: LinkPlatform.lichess,
            username: 'alex_r64',
            verified: true,
            blitz: 1742,
            seedPreview: 1700,
            seedSpeed: 'BLITZ',
          ),
          onLinked: (_) {},
        ),
      );

      expect(find.textContaining("you'll start at"), findsOneWidget);
      expect(find.textContaining('too few rated games'), findsNothing);

      // A real import overrides self-assessment — the cards are disabled.
      await tester.tap(find.text('Casual'), warnIfMissed: false);

      expect(picks, 0);
    },
  );
}

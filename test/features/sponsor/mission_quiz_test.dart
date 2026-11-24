import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/mission_card_block.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'sponsor_fakes.dart';

/// Phase 5, the player's half: a brand's quiz, taken for a code.
///
/// The rules worth pinning are the ones that are cheap to break silently — a
/// quiz reached from the card rather than from a dead progress counter, an
/// attempt that carries no answer key, a failure that says how many and never
/// which, and a code shown as a code rather than as an amount of zero.
void main() {
  testWidgets('a quiz mission offers the quiz instead of a progress count', (
    tester,
  ) async {
    // Its progress is something the player does here, so a bare "0/1" would
    // be a dead end — there is nothing else they could go and do.
    final repository = FakeSponsorRepository()
      ..nextClaims = [_quizClaim]
      ..nextAttempt = _attempt;

    await _pump(tester, repository);

    expect(find.text('Take the quiz'), findsOneWidget);
    expect(find.text('0/1'), findsNothing);
  });

  testWidgets('the attempt a player is served carries no answer key', (
    tester,
  ) async {
    // The one rule the whole feature turns on: a quiz that shipped its own
    // answers is one anybody passes with the network tab open, and the reward
    // behind it is real.
    final repository = FakeSponsorRepository()
      ..nextClaims = [_quizClaim]
      ..nextAttempt = _attempt;

    await _pump(tester, repository);

    final served = await repository.quiz(10);

    expect(
      served.questions.every((question) => question.correctIndex == null),
      isTrue,
    );
  });

  testWidgets('answering sends the picks and reports a pass', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = [_quizClaim]
      ..nextAttempt = _attempt
      ..nextQuizResult = const QuizResult(passed: true, correct: 1);

    await _pump(tester, repository);

    await tester.tap(find.text('Take the quiz'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scandinavia'));
    await tester.pump();

    await tester.tap(find.text('Submit answers'));
    await tester.pumpAndSettle();

    expect(repository.answered, [
      [1],
    ]);

    expect(find.textContaining('Passed'), findsOneWidget);
    // Nothing left to send once it is passed.
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('a failure says how many were right and never which', (
    tester,
  ) async {
    // Naming the miss would let somebody walk the quiz one question at a time.
    final repository = FakeSponsorRepository()
      ..nextClaims = [_quizClaim]
      ..nextAttempt = _attempt
      ..nextQuizResult = const QuizResult(correct: 0, passScore: 1);

    await _pump(tester, repository);

    await tester.tap(find.text('Take the quiz'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nowhere'));
    await tester.pump();

    await tester.tap(find.text('Submit answers'));
    await tester.pumpAndSettle();

    expect(find.textContaining('0 of 1 right'), findsOneWidget);
    expect(find.textContaining("We don't show which ones"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('an unanswered question is refused before anything is sent', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = [_quizClaim]
      ..nextAttempt = _attempt;

    await _pump(tester, repository);

    await tester.tap(find.text('Take the quiz'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit answers'));
    await tester.pumpAndSettle();

    expect(find.text('Answer every question first.'), findsOneWidget);
    expect(repository.answered, isEmpty);
  });

  testWidgets('a collected code is shown as a code, not as an amount', (
    tester,
  ) async {
    // A code mission holds no money at all — its ceiling is the size of the
    // pool — so an amount would read as a reward of zero.
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .brandQuiz,
          state: .paid,
          rewardType: .promoCode,
          category: 'BRAND',
          progress: 1,
          threshold: 1,
          rewardCode: 'NORDWING-7X2',
          needsQuiz: true,
        ),
      ];

    await _pump(tester, repository);

    expect(find.text('NORDWING-7X2'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });
}

const _quizClaim = MissionClaim(
  claimId: 1,
  missionId: 10,
  template: .brandQuiz,
  state: .active,
  rewardType: .promoCode,
  category: 'BRAND',
  progress: 0,
  threshold: 1,
  needsQuiz: true,
);

const _attempt = QuizAttempt(
  missionId: 10,
  title: 'About Nordwing',
  questions: [
    SponsorQuizQuestion(
      prompt: 'Where does Nordwing fly?',
      options: ['Nowhere', 'Scandinavia'],
    ),
  ],
);

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(700, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 1, nickname: 'player'),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: MissionCardBlock()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

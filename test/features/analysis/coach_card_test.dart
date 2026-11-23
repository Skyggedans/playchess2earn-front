import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/i18n/providers.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/coach.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/coach_repository.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_view.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/coach_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

final _l10n = AppLocale.en.buildSync().analysis.coach;

const _moves = [
  MoveAnalysis(ply: 1, side: .white, san: 'e4'),
  MoveAnalysis(ply: 2, side: .black, san: 'e5'),
  MoveAnalysis(ply: 3, side: .white, san: 'Qh5'),
  MoveAnalysis(ply: 4, side: .black, san: 'Ke7'),
];

/// A device whose player chose [_language].
class _ChosenLanguage extends AppLanguageNotifier {
  _ChosenLanguage(this._language);

  final AppLanguage _language;

  @override
  AppLanguage build() => _language;
}

/// Recaps handed out in turn, the last one repeated.
class _FakeAnalysis implements AnalysisRepository {
  _FakeAnalysis(this.narratives);

  final List<GameNarrative> narratives;
  final List<String> langs = [];

  @override
  Future<GameAnalysis> getAnalysis(String gameId, int round) async =>
      const GameAnalysis(status: .ready, moves: _moves);

  @override
  Future<GameNarrative> getNarrative(
    String gameId,
    int round,
    String lang,
  ) async {
    langs.add(lang);

    return narratives.length > 1 ? narratives.removeAt(0) : narratives.single;
  }
}

/// A coach whose answers the test writes by hand.
class _FakeCoach implements CoachRepository {
  final List<CoachQuestion> questions = [];
  StreamController<CoachEvent>? _answer;

  @override
  Stream<CoachEvent> ask(CoachQuestion question) {
    questions.add(question);

    final answer = StreamController<CoachEvent>();

    _answer = answer;

    return answer.stream;
  }

  void write(CoachEvent event) => _answer!.add(event);

  void reject(CoachRejectionReason reason) {
    _answer!.addError(CoachRejected(reason));
    unawaited(_answer!.close());
  }
}

const _ready = GameNarrative(
  status: .ready,
  text:
      'White went for the queen early with 2. Qh5 and black answered 2... '
      'Ke7, walking the king out.',
);

Future<({_FakeCoach coach, _FakeAnalysis analysis, List<int> seeks})> _pump(
  WidgetTester tester, {
  bool isSignedIn = true,
  AppLanguage language = .en,
  List<GameNarrative> narratives = const [_ready],
  VoidCallback? onSignIn,
  Widget Function(ValueChanged<int> onSeek)? child,
}) async {
  final coach = _FakeCoach();
  final analysis = _FakeAnalysis(List.of(narratives));
  final seeks = <int>[];

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => isSignedIn ? const User(id: 1, nickname: 'me') : null,
        ),
        analysisRepositoryProvider('g1').overrideWithValue(analysis),
        coachRepositoryProvider('g1').overrideWithValue(coach),
        appLanguageProvider.overrideWith(() => _ChosenLanguage(language)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child:
                  child?.call(seeks.add) ??
                  CoachCard(
                    gameId: 'g1',
                    round: 1,
                    moves: _moves,
                    onSeek: seeks.add,
                    onSignIn: onSignIn,
                  ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();

  return (coach: coach, analysis: analysis, seeks: seeks);
}

Finder _recap() => find.byKey(const ValueKey('coach-recap-text'));

Finder _link(String move) => find.bySemanticsLabel(_l10n.showMove(move: move));

/// The AI recap of a finished game sits on its page as the Coach card, and the
/// player talks to the coach about the game under it (EG-795).
void main() {
  group('the recap', () {
    testWidgets('is on the card, in the app\'s language, without opening '
        'anything', (tester) async {
      final (:analysis, coach: _, seeks: _) = await _pump(tester);

      expect(find.byKey(E2eKeys.coachCard), findsOneWidget);
      expect(find.text(_l10n.recapTitle), findsOneWidget);
      expect(
        find.textContaining('walking the king out', findRichText: true),
        findsOneWidget,
      );
      expect(analysis.langs, ['en']);
    });

    testWidgets('names the game\'s moves as links that take the board to '
        'them', (tester) async {
      final handle = tester.ensureSemantics();
      final (:seeks, coach: _, analysis: _) = await _pump(tester);

      await tester.tap(_link('2. Qh5'));
      await tester.tap(_link('2... Ke7'));

      expect(seeks, [3, 4]);

      handle.dispose();
    });

    testWidgets('folds away and back', (tester) async {
      await _pump(tester);

      await tester.tap(find.byKey(const ValueKey('coach-recap-toggle')));
      await tester.pump();

      expect(_recap(), findsNothing);

      await tester.tap(find.byKey(const ValueKey('coach-recap-toggle')));
      await tester.pump();

      expect(_recap(), findsOneWidget);
    });

    testWidgets('says it waits for the engine while pending, and appears '
        'once it is written', (tester) async {
      await _pump(
        tester,
        narratives: const [
          GameNarrative(status: .pending),
          _ready,
        ],
      );

      expect(find.text(_l10n.recapPending), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump();

      expect(_recap(), findsOneWidget);
    });

    testWidgets('that failed says so and can be asked for again', (
      tester,
    ) async {
      final (:analysis, coach: _, seeks: _) = await _pump(
        tester,
        narratives: const [
          GameNarrative(status: .failed),
          _ready,
        ],
      );

      expect(find.text(_l10n.recapFailed), findsOneWidget);

      await tester.tap(find.text(_l10n.retry));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump();

      expect(_recap(), findsOneWidget);
      expect(analysis.langs, hasLength(2));
    });
  });

  group('the language', () {
    for (final language in AppLanguage.values) {
      testWidgets('the recap and the coach are asked in ${language.code} '
          'when the site is', (tester) async {
        final (:coach, :analysis, seeks: _) = await _pump(
          tester,
          language: language,
        );

        expect(analysis.langs, [language.code]);

        await tester.tap(find.text(_l10n.prompts.whereLost));
        await tester.pump();

        expect(coach.questions.single.lang, language.code);
      });
    }
  });

  group('the coach', () {
    testWidgets('is asked by a signed-out viewer only after signing in', (
      tester,
    ) async {
      var signIns = 0;

      await _pump(tester, isSignedIn: false, onSignIn: () => signIns++);

      expect(_recap(), findsOneWidget);
      expect(find.byKey(E2eKeys.coachInput), findsNothing);
      expect(find.text(_l10n.signedOut), findsOneWidget);

      await tester.tap(find.text(_l10n.signIn));

      expect(signIns, 1);
    });

    testWidgets('a quick prompt asks it, and the answer is shown as it is '
        'written, then the free questions left', (tester) async {
      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      expect(find.text(_l10n.prompts.bestPlay), findsOneWidget);
      expect(find.text(_l10n.prompts.biggestBlunder), findsOneWidget);

      await tester.tap(find.text(_l10n.prompts.whereLost));
      await tester.pump();

      expect(coach.questions.single.question, _l10n.prompts.whereLost);
      expect(coach.questions.single.lang, 'en');
      expect(coach.questions.single.round, 1);

      coach.write(const CoachDelta(text: 'You lost with '));
      await tester.pump();

      expect(
        find.textContaining('You lost with', findRichText: true),
        findsOneWidget,
      );

      coach.write(const CoachDelta(text: '2... Ke7.'));
      await tester.pump();

      expect(
        find.textContaining('You lost with 2... Ke7.', findRichText: true),
        findsNothing,
        reason: 'the move is a link, not part of the plain text',
      );
      expect(find.text('2... Ke7'), findsWidgets);

      coach.write(const CoachDone(remainingFreeQuestions: 1));
      await tester.pump();

      expect(find.text(_l10n.freeLeft(n: 1)), findsOneWidget);
      expect(
        find.byKey(const ValueKey('coach-answer-streaming')),
        findsNothing,
      );
    });

    testWidgets('a typed question is sent with the conversation before '
        'it, the player\'s on the right and the coach\'s on the left', (
      tester,
    ) async {
      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      await tester.enterText(find.byKey(E2eKeys.coachInput), 'Why Ke7?');
      await tester.tap(find.byKey(E2eKeys.coachSend));
      await tester.pump();

      coach.write(const CoachDelta(text: 'It walks into checks.'));
      coach.write(const CoachDone(remainingFreeQuestions: 1));
      await tester.pump();

      expect(
        tester.getCenter(find.text('Why Ke7?')).dx,
        greaterThan(
          tester
              .getCenter(
                find.textContaining('walks into', findRichText: true).first,
              )
              .dx,
        ),
      );

      await tester.enterText(find.byKey(E2eKeys.coachInput), 'And then?');
      await tester.tap(find.byKey(E2eKeys.coachSend));
      await tester.pump();

      expect(coach.questions.last.history, const [
        CoachTurn(role: .user, text: 'Why Ke7?'),
        CoachTurn(role: .assistant, text: 'It walks into checks.'),
      ]);
    });

    testWidgets('a move named in an answer takes the board to it', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final (:coach, :seeks, analysis: _) = await _pump(tester);

      await tester.enterText(find.byKey(E2eKeys.coachInput), 'Where?');
      await tester.tap(find.byKey(E2eKeys.coachSend));
      await tester.pump();
      coach.write(const CoachDelta(text: 'Right at 2. Qh5 already.'));
      coach.write(const CoachDone(remainingFreeQuestions: 1));
      await tester.pump();

      await tester.tap(_link('2. Qh5').last);

      expect(seeks, [3]);

      handle.dispose();
    });

    testWidgets('an answer broken off is thrown away, the question handed '
        'back, and the player told it was not counted', (tester) async {
      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      await tester.enterText(find.byKey(E2eKeys.coachInput), 'Why?');
      await tester.tap(find.byKey(E2eKeys.coachSend));
      await tester.pump();
      coach.write(const CoachDelta(text: 'Half an answ'));
      await tester.pump();
      coach.write(const CoachAnswerFailed(failure: .failed));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Half an answ', findRichText: true),
        findsNothing,
      );
      expect(find.text(_l10n.failed), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(E2eKeys.coachInput))
            .controller
            ?.text,
        'Why?',
      );
    });

    testWidgets('a refused question says what the coach answers about', (
      tester,
    ) async {
      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      await tester.enterText(find.byKey(E2eKeys.coachInput), 'A joke?');
      await tester.tap(find.byKey(E2eKeys.coachSend));
      await tester.pump();
      coach.write(const CoachAnswerFailed(failure: .refused));
      await tester.pump();

      expect(find.text(_l10n.refused), findsOneWidget);
    });

    testWidgets('today\'s free questions used, it says when they come back '
        'and offers nothing to ask with', (tester) async {
      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      await tester.tap(find.text(_l10n.prompts.whereLost));
      await tester.pump();
      coach.reject(.quotaExceeded);
      await tester.pump();
      await tester.pump();

      expect(
        find.text(
          'You\'ve used today\'s 2 free questions — they come back at '
          '00:00 UTC',
        ),
        findsOneWidget,
      );
      expect(find.byKey(E2eKeys.coachInput), findsNothing);
      expect(find.byKey(E2eKeys.coachSend), findsNothing);
      expect(find.text(_l10n.prompts.whereLost), findsNothing);
    });

    testWidgets('says so when it is off, or the analysis is not ready yet', (
      tester,
    ) async {
      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      for (final (reason, text) in [
        (CoachRejectionReason.unavailable, _l10n.unavailable),
        (CoachRejectionReason.analysisNotReady, _l10n.analysisNotReady),
        (CoachRejectionReason.gameNotFinished, _l10n.gameNotFinished),
      ]) {
        await tester.enterText(find.byKey(E2eKeys.coachInput), 'Why?');
        await tester.tap(find.byKey(E2eKeys.coachSend));
        await tester.pump();
        coach.reject(reason);
        await tester.pump();
        await tester.pump();

        expect(find.text(text), findsOneWidget, reason: '$reason');
        expect(find.byKey(E2eKeys.coachInput), findsOneWidget);
      }
    });

    testWidgets('a session that ran out on the way asks to sign in again', (
      tester,
    ) async {
      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      await tester.tap(find.text(_l10n.prompts.whereLost));
      await tester.pump();
      coach.reject(.signedOut);
      await tester.pump();
      await tester.pump();

      expect(find.text(_l10n.signedOut), findsOneWidget);
      expect(find.byKey(E2eKeys.coachInput), findsNothing);
    });
  });

  // 390: a phone, where the analysis is the board's tab; 320: the desktop's
  // right-hand column.
  for (final width in [390.0, 320.0]) {
    testWidgets('$width wide, a long conversation fits the card', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      for (final question in ['Where did I lose the game, exactly?', 'Why?']) {
        await tester.enterText(find.byKey(E2eKeys.coachInput), question);
        await tester.tap(find.byKey(E2eKeys.coachSend));
        await tester.pump();
        coach.write(
          CoachDelta(
            text: 'A long answer that wraps over many lines: ${'2. Qh5 ' * 30}',
          ),
        );
        coach.write(const CoachDone(remainingFreeQuestions: 1));
        await tester.pump();
      }

      expect(tester.takeException(), isNull);

      final card = tester.getRect(find.byKey(E2eKeys.coachCard));

      expect(card.width, lessThanOrEqualTo(width));
      expect(card.right, lessThanOrEqualTo(width));
      expect(
        tester.getSize(find.byKey(E2eKeys.coachInput)).width,
        greaterThan(150),
      );

      for (final prompt in [
        _l10n.prompts.whereLost,
        _l10n.prompts.bestPlay,
        _l10n.prompts.biggestBlunder,
      ]) {
        expect(
          tester.getRect(find.text(prompt)).right,
          lessThanOrEqualTo(width),
        );
      }
    });
  }

  testWidgets('the analysis column carries the Coach card, and the advantage '
      'card no longer opens a recap of its own', (tester) async {
    await _pump(
      tester,
      child: (onSeek) => AnalysisView(
        gameId: 'g1',
        round: 1,
        result: const AnalysisResultInfo(
          whiteNickname: 'w',
          blackNickname: 'b',
          whiteScore: '1',
          blackScore: '0',
          outcome: .whiteWon,
          headline: 'w wins',
          endingText: 'Checkmate',
        ),
        navigation: AnalysisNavigation(
          currentPly: 4,
          onSeek: onSeek,
          onFirst: () {},
          onPrevious: () {},
          onNext: () {},
          onLast: () {},
        ),
      ),
    );

    expect(find.byKey(E2eKeys.coachCard), findsOneWidget);
    expect(find.byTooltip(_l10n.recapTitle), findsNothing);
    expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
  });
}

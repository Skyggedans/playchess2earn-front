import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/coach.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/coach_repository.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_view.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_moves.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

final _t = AppLocale.en.buildSync().analysis;
final _l10n = _t.coach;

/// 1. e4 e5 2. Qh5 Ke7??, where the engine wanted 2... Nc6.
const _moves = [
  MoveAnalysis(ply: 1, side: .white, san: 'e4', uci: 'e2e4'),
  MoveAnalysis(ply: 2, side: .black, san: 'e5', uci: 'e7e5'),
  MoveAnalysis(ply: 3, side: .white, san: 'Qh5', uci: 'd1h5'),
  MoveAnalysis(
    ply: 4,
    side: .black,
    san: 'Ke7',
    uci: 'e8e7',
    bestMove: 'b8c6',
    cpLoss: 600,
    quality: .blunder,
  ),
];

const _analysis = GameAnalysis(status: .ready, moves: _moves);

/// Recaps handed out in turn, the last one repeated.
class _FakeAnalysis implements AnalysisRepository {
  _FakeAnalysis(this.narratives, this.unlockState);

  final List<GameNarrative> narratives;
  final List<String> langs = [];

  /// The player's unlock of the round, as the server holds it (EG-807).
  AnalysisUnlock unlockState;
  int spends = 0;

  @override
  Future<AnalysisUnlock> getUnlock(String gameId, int round) async =>
      unlockState;

  /// A credit spent: unlocked, or ten more once they are used.
  @override
  Future<AnalysisUnlock> unlock(String gameId, int round) async {
    spends += 1;

    return unlockState = AnalysisUnlock(
      isUnlocked: true,
      questionsLeft: 10,
      creditBalance: unlockState.creditBalance - 1,
      questionsPerCredit: 10,
    );
  }

  @override
  Future<GameAnalysis> getAnalysis(String gameId, int round) async => _analysis;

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

  void answer(String text, {int remaining = 1}) {
    write(CoachDelta(text: text));
    write(CoachDone(remainingFreeQuestions: remaining));
  }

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

/// The move list on a board of its own: seeking moves the cursor, as the
/// game page's does.
class _Host extends HookWidget {
  const _Host({
    required this.seeks,
    this.onSignIn,
    this.onUnlock,
    this.isInView = false,
  });

  final List<int> seeks;
  final VoidCallback? onSignIn;
  final VoidCallback? onUnlock;

  /// The whole analysis column rather than the move list alone.
  final bool isInView;

  @override
  Widget build(BuildContext context) {
    final ply = useState<int?>(null);

    void seek(int target) {
      seeks.add(target);
      ply.value = target;
    }

    final navigation = AnalysisNavigation(
      currentPly: ply.value,
      onSeek: seek,
      onFirst: () => seek(1),
      onPrevious: () => seek((ply.value ?? 1) - 1),
      onNext: () => seek((ply.value ?? 0) + 1),
      onLast: () => seek(_moves.length),
    );

    if (isInView) {
      return AnalysisView(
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
        navigation: navigation,
        onSignIn: onSignIn,
        onUnlock: onUnlock,
      );
    }

    return AnalysisMoves(
      gameId: 'g1',
      round: 1,
      analysis: _analysis,
      navigation: navigation,
      onSignIn: onSignIn,
      onUnlock: onUnlock,
      maxListHeight: null,
    );
  }
}

/// Unlocked, with every question still to ask.
const _unlocked = AnalysisUnlock(
  isUnlocked: true,
  questionsLeft: 10,
  creditBalance: 1,
  questionsPerCredit: 10,
);

Future<({_FakeCoach coach, _FakeAnalysis analysis, List<int> seeks})> _pump(
  WidgetTester tester, {
  bool isSignedIn = true,
  List<GameNarrative> narratives = const [_ready],
  AnalysisUnlock unlock = _unlocked,
  VoidCallback? onSignIn,
  VoidCallback? onUnlock,
  bool isInView = false,
}) async {
  final coach = _FakeCoach();
  final analysis = _FakeAnalysis(List.of(narratives), unlock);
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
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: _Host(
                seeks: seeks,
                onSignIn: onSignIn,
                onUnlock: onUnlock,
                isInView: isInView,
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

/// The note's "… was best." — a span of its headline.
Finder _best() =>
    find.textContaining(_t.bestWas(move: 'b8c6'), findRichText: true);

Finder _thread(int? ply) => find.byKey(E2eKeys.coachThread(ply));

Finder _move(String san) =>
    find.descendant(of: find.byType(AnalysisMoves), matching: find.text(san));

Future<void> _tapAndPump(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump();
}

Future<void> _ask(WidgetTester tester, String question) async {
  await tester.enterText(find.byKey(E2eKeys.coachInput), question);
  await _tapAndPump(tester, find.byKey(E2eKeys.coachSend));
}

/// The move list is the game's review: the AI recap is its first row, and
/// every move of it can be talked over with the coach right where it stands,
/// in a thread of its own (EG-806).
void main() {
  group('the summary row', () {
    testWidgets('is the first row of the move list, above the first move, '
        'with the recap in the app\'s language', (tester) async {
      final (:analysis, coach: _, seeks: _) = await _pump(tester);

      final summary = find.byKey(E2eKeys.reviewSummary);

      expect(
        find.descendant(of: find.byType(AnalysisMoves), matching: summary),
        findsOneWidget,
      );
      expect(
        tester.getRect(summary).bottom,
        lessThanOrEqualTo(tester.getRect(_move('e4')).top),
      );
      expect(find.text(_l10n.summaryTitle), findsOneWidget);
      expect(
        find.textContaining('walking the king out', findRichText: true),
        findsOneWidget,
      );
      expect(analysis.langs, ['en']);
    });

    testWidgets('folds away and back', (tester) async {
      await _pump(tester);

      await _tapAndPump(
        tester,
        find.byKey(const ValueKey('coach-recap-toggle')),
      );

      expect(_recap(), findsNothing);

      await _tapAndPump(
        tester,
        find.byKey(const ValueKey('coach-recap-toggle')),
      );

      expect(_recap(), findsOneWidget);
    });

    testWidgets('says it waits for the engine while pending, and shows the '
        'recap once it is written', (tester) async {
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

    testWidgets('names the game\'s moves as links that take the board to '
        'them', (tester) async {
      final handle = tester.ensureSemantics();
      final (:seeks, coach: _, analysis: _) = await _pump(tester);

      await tester.tap(_link('2. Qh5'));
      await tester.tap(_link('2... Ke7'));

      expect(seeks, [3, 4]);

      handle.dispose();
    });

    testWidgets('opens the thread about the whole game, which asks with no '
        'ply', (tester) async {
      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      expect(_thread(null), findsNothing);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAskGame));

      expect(_thread(null), findsOneWidget);
      expect(
        tester.getRect(_thread(null)).bottom,
        lessThanOrEqualTo(tester.getRect(_move('e4')).top),
        reason: 'the game\'s thread opens in the summary, above the moves',
      );

      await _tapAndPump(tester, find.text(_l10n.prompts.whereLost));

      expect(coach.questions.single.question, _l10n.prompts.whereLost);
      expect(coach.questions.single.ply, isNull);
      expect(coach.questions.single.round, 1);
      expect(coach.questions.single.lang, 'en');
    });
  });

  group('a move\'s thread', () {
    testWidgets('opens from Ask coach beside a blunder\'s "was best", takes '
        'the board to the move and sits right under it', (tester) async {
      final (:seeks, coach: _, analysis: _) = await _pump(tester);

      final ask = find.byKey(E2eKeys.coachAsk(4));

      expect(ask, findsOneWidget, reason: 'always shown on a flagged move');
      expect(
        (tester.getCenter(ask).dy - tester.getCenter(_best()).dy).abs(),
        lessThan(24),
        reason: 'next to the engine\'s better move',
      );

      await _tapAndPump(tester, ask);

      expect(seeks, [4]);
      expect(_thread(4), findsOneWidget);
      expect(
        tester.getRect(_thread(4)).top,
        greaterThanOrEqualTo(tester.getRect(_move('Ke7')).bottom),
      );
      expect(
        tester.getRect(_thread(4)).top,
        greaterThanOrEqualTo(tester.getRect(_best()).bottom),
      );
    });

    testWidgets('offers the prompts about a move and asks with its ply, the '
        'thread\'s own conversation going with every question', (tester) async {
      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAsk(4)));

      for (final prompt in [
        _l10n.movePrompts.whyMistake,
        _l10n.movePrompts.bestInstead,
        _l10n.movePrompts.idea,
      ]) {
        expect(find.text(prompt), findsOneWidget, reason: prompt);
      }

      expect(find.text(_l10n.prompts.whereLost), findsNothing);

      await _tapAndPump(tester, find.text(_l10n.movePrompts.whyMistake));

      expect(coach.questions.single.ply, 4);
      expect(coach.questions.single.history, isEmpty);

      coach.write(const CoachDelta(text: 'The king walks '));
      await tester.pump();

      expect(
        find.textContaining('The king walks', findRichText: true),
        findsOneWidget,
        reason: 'the answer shows as it is written',
      );

      coach.write(const CoachDelta(text: 'into checks.'));
      coach.write(const CoachDone(remainingFreeQuestions: 1));
      await tester.pump();

      await _ask(tester, 'And then?');

      expect(coach.questions.last.ply, 4);
      expect(coach.questions.last.history, [
        CoachTurn(role: .user, text: _l10n.movePrompts.whyMistake),
        const CoachTurn(role: .assistant, text: 'The king walks into checks.'),
      ]);
    });

    testWidgets('is one open at a time, each keeping its own conversation', (
      tester,
    ) async {
      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAskGame));
      await _ask(tester, 'Who was better?');
      coach.answer('White, all game.');
      await tester.pump();

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAsk(4)));

      expect(_thread(null), findsNothing);
      expect(_thread(4), findsOneWidget);
      expect(find.text('Who was better?'), findsNothing);

      await _ask(tester, 'Why Ke7?');

      expect(coach.questions.last.history, isEmpty);

      coach.answer('It loses.');
      await tester.pump();

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAskGame));

      expect(_thread(4), findsNothing);
      expect(find.text('Who was better?'), findsOneWidget);
    });

    testWidgets('a move named in an answer takes the board to it', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final (:coach, :seeks, analysis: _) = await _pump(tester);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAsk(4)));
      await _ask(tester, 'Where?');
      coach.answer('It started at 2. Qh5 already.');
      await tester.pump();

      await tester.tap(_link('2. Qh5').last);

      expect(seeks.last, 3);

      handle.dispose();
    });

    testWidgets('on a touch screen, a sound move offers Ask coach once it is '
        'the move on the board, and a second tap on it opens the thread', (
      tester,
    ) async {
      final (:seeks, coach: _, analysis: _) = await _pump(tester);

      expect(find.byKey(E2eKeys.coachAsk(1)), findsNothing);

      await _tapAndPump(tester, _move('e4'));

      expect(seeks, [1]);
      expect(find.byKey(E2eKeys.coachAsk(1)), findsOneWidget);
      expect(find.byKey(E2eKeys.coachAsk(3)), findsNothing);

      await _tapAndPump(tester, _move('e4'));

      expect(_thread(1), findsOneWidget);
      expect(find.text(_l10n.movePrompts.idea), findsOneWidget);
      expect(
        find.text(_l10n.movePrompts.whyMistake),
        findsNothing,
        reason: 'a sound move is not asked why it is a mistake',
      );
    });

    testWidgets(
      'with a mouse, hovering a move reveals its Ask coach',
      variant: TargetPlatformVariant.only(.macOS),
      (tester) async {
        final (:coach, :seeks, analysis: _) = await _pump(tester);

        expect(find.byKey(E2eKeys.coachAsk(1)), findsNothing);

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);

        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(_move('e4')));
        await tester.pump();

        expect(find.byKey(E2eKeys.coachAsk(1)), findsOneWidget);

        await _tapAndPump(tester, find.byKey(E2eKeys.coachAsk(1)));

        expect(seeks, [1]);
        expect(_thread(1), findsOneWidget);

        await _tapAndPump(tester, find.text(_l10n.movePrompts.idea));

        expect(coach.questions.single.ply, 1);
      },
    );
  });

  group('the questions left', () {
    testWidgets('are the round\'s, and an answer says how many are left', (
      tester,
    ) async {
      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAsk(4)));

      expect(find.text(_l10n.questionsLeft(n: 10)), findsOneWidget);

      await _ask(tester, 'Why?');
      coach.answer('Because.');
      await tester.pump();

      expect(find.text(_l10n.questionsLeft(n: 1)), findsOneWidget);
    });

    testWidgets('used up, every thread is locked, offering ten more for a '
        'credit, with nothing left to ask with', (tester) async {
      var unlocks = 0;
      final (:coach, analysis: _, seeks: _) = await _pump(
        tester,
        onUnlock: () => unlocks++,
      );

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAsk(4)));
      await _tapAndPump(tester, find.text(_l10n.movePrompts.whyMistake));
      coach.reject(.questionsExhausted);
      await tester.pump();
      await tester.pump();

      expect(find.text(_l10n.questionsExhausted), findsOneWidget);
      expect(find.text(_l10n.moreQuestions(n: 10)), findsOneWidget);
      expect(find.byKey(E2eKeys.coachInput), findsNothing);
      expect(find.byKey(E2eKeys.coachSend), findsNothing);
      expect(find.text(_l10n.movePrompts.idea), findsNothing);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachUnlock));

      expect(unlocks, 1);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAskGame));

      expect(find.text(_l10n.questionsExhausted), findsOneWidget);
      expect(find.byKey(E2eKeys.coachInput), findsNothing);
    });

    testWidgets('a credit spent from one thread opens every thread of the '
        'round again with the questions it bought', (tester) async {
      final (:coach, :analysis, seeks: _) = await _pump(tester);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAskGame));
      await _tapAndPump(tester, find.text(_l10n.prompts.whereLost));
      coach.reject(.questionsExhausted);
      await tester.pump();
      await tester.pump();
      await _tapAndPump(tester, find.byKey(E2eKeys.coachAsk(4)));

      // The move's thread never asked, and is locked all the same.
      expect(find.text(_l10n.questionsExhausted), findsOneWidget);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachUnlock));
      await tester.pump();

      expect(analysis.spends, 1);
      expect(find.text(_l10n.questionsLeft(n: 10)), findsOneWidget);
      expect(find.byKey(E2eKeys.coachInput), findsOneWidget);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAskGame));

      expect(find.text(_l10n.questionsExhausted), findsNothing);
      expect(find.byKey(E2eKeys.coachInput), findsOneWidget);
    });

    testWidgets('a round not unlocked locks the threads with the unlock for a '
        'credit, and the coach\'s ANALYSIS_LOCKED does the same', (
      tester,
    ) async {
      final (:coach, :analysis, seeks: _) = await _pump(tester);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAsk(4)));
      await _tapAndPump(tester, find.text(_l10n.movePrompts.whyMistake));
      coach.reject(.locked);
      await tester.pump();
      await tester.pump();

      expect(find.text(_l10n.locked), findsOneWidget);
      expect(find.text(_l10n.unlock), findsOneWidget);
      expect(find.byKey(E2eKeys.coachInput), findsNothing);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachUnlock));
      await tester.pump();

      expect(analysis.spends, 1);
      expect(find.byKey(E2eKeys.coachInput), findsOneWidget);
    });

    testWidgets('with no credit, the locked line offers the packs', (
      tester,
    ) async {
      await _pump(
        tester,
        unlock: const AnalysisUnlock(
          isUnlocked: false,
          questionsLeft: 0,
          creditBalance: 0,
          questionsPerCredit: 10,
        ),
      );

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAsk(4)));

      expect(find.text(_l10n.locked), findsOneWidget);
      expect(find.text(_l10n.buyCredits), findsOneWidget);
    });
  });

  group('the summary, paid since EG-807', () {
    testWidgets('not unlocked, the unlock takes the recap\'s place, and once '
        'a credit is spent the recap is read again and shown', (tester) async {
      final (:analysis, coach: _, seeks: _) = await _pump(
        tester,
        narratives: const [
          GameNarrative(status: .locked, reason: .unlock),
          _ready,
        ],
        unlock: const AnalysisUnlock(
          isUnlocked: false,
          questionsLeft: 0,
          creditBalance: 2,
          questionsPerCredit: 10,
        ),
      );

      await tester.pump();

      expect(_recap(), findsNothing);
      expect(find.byKey(E2eKeys.analysisUnlock), findsOneWidget);

      await tester.tap(find.byKey(E2eKeys.analysisUnlockSpend));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump();

      expect(analysis.spends, 1);
      expect(_recap(), findsOneWidget);
      expect(analysis.langs, hasLength(2));
    });

    testWidgets('an earlier round of a series still being played says it is '
        'available when the match ends, and offers nothing to buy', (
      tester,
    ) async {
      await _pump(
        tester,
        narratives: const [
          GameNarrative(status: .locked, reason: .gameNotFinished),
        ],
      );

      expect(find.text(_l10n.recapGameNotFinished), findsOneWidget);
      expect(find.byKey(E2eKeys.analysisUnlock), findsNothing);
    });

    testWidgets('a guest\'s locked recap asks them to sign in', (tester) async {
      var signIns = 0;

      await _pump(
        tester,
        isSignedIn: false,
        onSignIn: () => signIns++,
        narratives: const [GameNarrative(status: .locked, reason: .signIn)],
      );

      expect(find.text(_t.unlock.signIn), findsOneWidget);

      await tester.tap(find.text(_t.unlock.signInAction));

      expect(signIns, 1);
    });
  });

  testWidgets('a signed-out viewer reads the recap and is asked to sign in '
      'to talk', (tester) async {
    var signIns = 0;

    await _pump(tester, isSignedIn: false, onSignIn: () => signIns++);

    expect(_recap(), findsOneWidget);

    await _tapAndPump(tester, find.byKey(E2eKeys.coachAsk(4)));

    expect(find.byKey(E2eKeys.coachInput), findsNothing);
    expect(find.text(_l10n.signedOut), findsOneWidget);

    await tester.tap(find.text(_l10n.signIn));

    expect(signIns, 1);
  });

  testWidgets('the analysis column has no Coach card of its own: the review '
      'is the move list', (tester) async {
    await _pump(tester, isInView: true);
    await tester.pump();

    expect(find.byKey(E2eKeys.reviewSummary), findsOneWidget);
    expect(find.byKey(E2eKeys.coachInput), findsNothing);
    expect(find.text(_l10n.title), findsNothing);
  });

  // 390: a phone; 320: the desktop's right-hand column.
  for (final width in [390.0, 320.0]) {
    testWidgets('$width wide, a move\'s thread with a long conversation fits '
        'the list', (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final (:coach, analysis: _, seeks: _) = await _pump(tester);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachAsk(4)));

      for (final question in ['Why is this so bad, exactly?', 'Why?']) {
        await _ask(tester, question);
        coach.answer('A long answer over many lines: ${'2. Qh5 ' * 30}');
        await tester.pump();
      }

      expect(tester.takeException(), isNull);

      final list = tester.getRect(find.byType(AnalysisMoves));

      expect(list.right, lessThanOrEqualTo(width));
      expect(tester.getRect(_thread(4)).right, lessThanOrEqualTo(list.right));
      expect(
        tester.getSize(find.byKey(E2eKeys.coachInput)).width,
        greaterThan(150),
      );

      for (final prompt in [
        _l10n.movePrompts.whyMistake,
        _l10n.movePrompts.bestInstead,
        _l10n.movePrompts.idea,
      ]) {
        expect(
          tester.getRect(find.text(prompt)).right,
          lessThanOrEqualTo(width),
        );
      }
    });
  }
}

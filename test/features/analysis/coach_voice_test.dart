import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/speech/providers/speech.dart';
import 'package:playchess2earn/src/core/speech/speech.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/coach_speech.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/coach.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/coach_repository.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_moves.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

final _l10n = AppLocale.en.buildSync().analysis.coach;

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

class _FakeAnalysis implements AnalysisRepository {
  @override
  Future<AnalysisUnlock> getUnlock(String gameId, int round) async =>
      const AnalysisUnlock(
        isUnlocked: true,
        questionsLeft: 10,
        creditBalance: 1,
        questionsPerCredit: 10,
      );

  @override
  Future<AnalysisUnlock> unlock(String gameId, int round) =>
      getUnlock(gameId, round);

  @override
  Future<GameAnalysis> getAnalysis(String gameId, int round) async => _analysis;

  @override
  Future<GameNarrative> getNarrative(
    String gameId,
    int round,
    String lang,
  ) async => const GameNarrative(status: .ready, text: 'Black walked out.');
}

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

  void answer(String text) {
    _answer!
      ..add(CoachDelta(text: text))
      ..add(const CoachDone(remainingFreeQuestions: 9));
  }
}

/// The browser's speech, driven by hand: what it hears is the test's to say,
/// and what it reads is written down.
class _FakeSpeech implements SpeechBridge {
  _FakeSpeech({this.canListen = true, this.canSpeak = true});

  @override
  final bool canListen;

  @override
  final bool canSpeak;

  final List<({String text, String lang})> spoken = [];
  final List<String> listenLangs = [];
  int stops = 0;
  Completer<String?>? _hearing;
  ValueChanged<String>? _onHeard;
  Completer<void>? _reading;

  @override
  Future<String?> listen({
    required String lang,
    required ValueChanged<String> onHeard,
  }) {
    listenLangs.add(lang);
    _onHeard = onHeard;
    _hearing = Completer();

    return _hearing!.future;
  }

  void hear(String words) => _onHeard!(words);

  void finish(String? words) => _hearing!.complete(words);

  void deny() => _hearing!.completeError(const SpeechDeniedException());

  @override
  void stopListening() {
    if (_hearing case final hearing? when !hearing.isCompleted) {
      hearing.complete(null);
    }
  }

  @override
  Future<void> speak(String text, {required String lang}) {
    spoken.add((text: text, lang: lang));
    _reading = Completer();

    return _reading!.future;
  }

  void doneReading() => _reading!.complete();

  @override
  void stopSpeaking() {
    stops += 1;

    if (_reading case final reading? when !reading.isCompleted) {
      reading.complete();
    }
  }
}

class _Host extends StatelessWidget {
  const _Host();

  @override
  Widget build(BuildContext context) {
    return AnalysisMoves(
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
      maxListHeight: null,
    );
  }
}

Future<({_FakeCoach coach, _FakeSpeech speech})> _pump(
  WidgetTester tester, {
  _FakeSpeech? speech,
}) async {
  final coach = _FakeCoach();
  final voice = speech ?? _FakeSpeech();

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 1, nickname: 'me'),
        ),
        analysisRepositoryProvider('g1').overrideWithValue(_FakeAnalysis()),
        coachRepositoryProvider('g1').overrideWithValue(coach),
        speechBridgeProvider.overrideWithValue(voice),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: const Scaffold(body: SingleChildScrollView(child: _Host())),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
  await _tapAndPump(tester, find.byKey(E2eKeys.coachAskGame));

  return (coach: coach, speech: voice);
}

Future<void> _tapAndPump(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump();
}

/// The answer's Read aloud — not the recap's — showing [tooltip].
Finder _answerVoice(String tooltip) => find.descendant(
  of: find.byKey(E2eKeys.coachReadAloud),
  matching: find.byTooltip(tooltip),
);

String _field(WidgetTester tester) =>
    tester.widget<TextField>(find.byKey(E2eKeys.coachInput)).controller!.text;

/// The coach can be talked to and heard in a finished game's review (EG-897).
void main() {
  group('speaking to the coach', () {
    testWidgets('the microphone listens in the player\'s language, fills the '
        'field as the words come, sends the question once they stop and '
        'reads the answer aloud', (tester) async {
      final (:coach, :speech) = await _pump(tester);

      expect(find.byKey(E2eKeys.coachMic), findsOneWidget);
      expect(find.byTooltip(_l10n.voice.listen), findsOneWidget);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachMic));

      expect(speech.listenLangs, ['en']);
      expect(find.byTooltip(_l10n.voice.stopListening), findsOneWidget);
      expect(find.text(_l10n.voice.listening), findsOneWidget);

      speech.hear('Where did');
      await tester.pump();

      expect(_field(tester), 'Where did');

      speech.finish('Where did I lose?');
      await tester.pump();
      await tester.pump();

      expect(coach.questions.single.question, 'Where did I lose?');
      expect(find.text(_l10n.voice.listening), findsNothing);

      coach.answer('**2... Ke7** walked the king out.');
      await tester.pump();
      await tester.pump();

      expect(speech.spoken.single.text, '2... Ke7 walked the king out.');
      expect(speech.spoken.single.lang, 'en');
      expect(_answerVoice(_l10n.voice.stopReading), findsOneWidget);

      speech.doneReading();
      await tester.pump();

      expect(_answerVoice(_l10n.voice.readAloud), findsOneWidget);
    });

    testWidgets('a tap while listening stops it, and nothing said sends '
        'nothing', (tester) async {
      final (:coach, :speech) = await _pump(tester);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachMic));
      await _tapAndPump(tester, find.byKey(E2eKeys.coachMic));

      expect(coach.questions, isEmpty);
      expect(find.text(_l10n.voice.listening), findsNothing);
      expect(find.text(_l10n.voice.notHeard), findsOneWidget);
    });

    testWidgets('a blocked microphone says how to allow it', (tester) async {
      final (:coach, :speech) = await _pump(tester);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachMic));

      speech.deny();
      await tester.pump();
      await tester.pump();

      expect(find.text(_l10n.voice.micDenied), findsOneWidget);
      expect(coach.questions, isEmpty);
    });

    testWidgets('a browser that cannot hear speech shows no microphone', (
      tester,
    ) async {
      await _pump(tester, speech: _FakeSpeech(canListen: false));

      expect(find.byKey(E2eKeys.coachMic), findsNothing);
      expect(find.byKey(E2eKeys.coachInput), findsOneWidget);
    });
  });

  group('hearing the coach', () {
    testWidgets('an answer to a typed question is not read by itself, but its '
        'Read aloud reads it and a second tap stops it', (tester) async {
      final (:coach, :speech) = await _pump(tester);

      await tester.enterText(find.byKey(E2eKeys.coachInput), 'Why Ke7?');
      await _tapAndPump(tester, find.byKey(E2eKeys.coachSend));
      coach.answer('It walks the king into the queen\'s checks.');
      await tester.pump();
      await tester.pump();

      expect(speech.spoken, isEmpty);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachReadAloud));

      expect(
        speech.spoken.single.text,
        'It walks the king into the queen\'s checks.',
      );

      await _tapAndPump(tester, find.byKey(E2eKeys.coachReadAloud));

      expect(speech.stops, greaterThan(0));
      expect(_answerVoice(_l10n.voice.readAloud), findsOneWidget);
    });

    testWidgets('the recap of the game has a Read aloud of its own that '
        'reads the summary', (tester) async {
      final (coach: _, :speech) = await _pump(tester);

      await _tapAndPump(tester, find.byKey(E2eKeys.coachRecapReadAloud));

      expect(speech.spoken.single.text, 'Black walked out.');
      expect(
        find.descendant(
          of: find.byKey(E2eKeys.coachRecapReadAloud),
          matching: find.byIcon(Icons.stop_circle_outlined),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a browser that cannot speak shows no Read aloud', (
      tester,
    ) async {
      final (:coach, speech: _) = await _pump(
        tester,
        speech: _FakeSpeech(canSpeak: false),
      );

      await tester.enterText(find.byKey(E2eKeys.coachInput), 'Why Ke7?');
      await _tapAndPump(tester, find.byKey(E2eKeys.coachSend));
      coach.answer('Because.');
      await tester.pump();
      await tester.pump();

      expect(find.byKey(E2eKeys.coachReadAloud), findsNothing);
    });

    testWidgets('the game\'s thread offers to walk through the player\'s '
        'mistakes', (tester) async {
      final (:coach, speech: _) = await _pump(tester);

      await _tapAndPump(tester, find.text(_l10n.prompts.walkMistakes));

      expect(coach.questions.single.question, _l10n.prompts.walkMistakes);
    });
  });

  group('speakableCoachText', () {
    test('drops the markdown the coach writes, keeping its words', () {
      expect(
        speakableCoachText('**2... Ke7** was a _blunder_.\n\n# Plan\n- `Nc6`'),
        '2... Ke7 was a blunder. Plan. Nc6',
      );
    });
  });
}

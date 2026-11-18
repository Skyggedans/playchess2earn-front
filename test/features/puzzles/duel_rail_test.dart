import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/data/mappers/puzzles_mapper.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/duel_rail.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

PuzzlePlayer _player(
  String nickname, {
  int solved = 0,
  int misses = 0,
  bool isYou = false,
  int? rating,
  String? title,
}) => PuzzlePlayer(
  nickname: nickname,
  score: solved * 3,
  solved: solved,
  misses: misses,
  combo: 0,
  outcome: .pending,
  payout: 0,
  isYou: isYou,
  rating: rating,
  title: title,
);

PuzzleSession _duel(PuzzlePlayer opponent) {
  final now = DateTime(2026, 8, 1, 10);

  return PuzzleSession(
    id: 'abc123',
    mode: .duel,
    status: .running,
    stake: 10,
    pot: 20,
    seats: 2,
    serverNow: now,
    deadlineAt: now.add(const Duration(seconds: 90)),
    players: [_player('winged004', isYou: true, rating: 1480), opponent],
  );
}

Future<void> _pump(WidgetTester tester, PuzzleSession session) async {
  tester.view.physicalSize = const Size(420, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: DuelRail(session: session)),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

Size _fill(WidgetTester tester) =>
    tester.getSize(find.byKey(DuelRail.opponentProgressFillKey));

Size _track(WidgetTester tester) =>
    tester.getSize(find.byKey(DuelRail.opponentProgressKey));

void main() {
  testWidgets(
    'a titled opponent wears the title badge beside their name, on the same line',
    (tester) async {
      await _pump(
        tester,
        _duel(_player('kingslayer_x', rating: 1720, title: 'FM')),
      );

      final badge = find.byType(TitleBadge);

      expect(badge, findsOneWidget);
      expect(
        find.descendant(of: badge, matching: find.text('FM')),
        findsOneWidget,
      );

      final name = tester.getRect(find.text('kingslayer_x'));
      final pill = tester.getRect(badge);

      expect(pill.width, greaterThan(10));
      expect(pill.height, greaterThan(10));
      expect(pill.left, greaterThanOrEqualTo(name.right));
      expect(pill.center.dy, moreOrLessEquals(name.center.dy, epsilon: 2));
    },
  );

  testWidgets('the opponent’s puzzle rating is printed on the card', (
    tester,
  ) async {
    await _pump(tester, _duel(_player('kingslayer_x', rating: 1720)));

    final rating = find.textContaining('Opponent rating 1720');

    expect(rating, findsOneWidget);
    expect(tester.getSize(rating).height, greaterThan(8));
    expect(tester.getSize(rating).width, greaterThan(40));
    // Only the opponent's number: the viewer's own 1480 is not theirs to read.
    expect(find.textContaining('1480'), findsNothing);
  });

  testWidgets(
    'an opponent the server says nothing about shows no badge, no rating and no gap',
    (tester) async {
      await _pump(tester, _duel(_player('kingslayer_x')));

      expect(find.byType(TitleBadge), findsNothing);
      expect(find.textContaining('Opponent rating'), findsNothing);
      // The card still says what is at stake.
      expect(find.textContaining('Winner takes'), findsOneWidget);
      expect(find.text('kingslayer_x'), findsOneWidget);
    },
  );

  testWidgets('the progress bar is empty while the opponent is solving', (
    tester,
  ) async {
    await _pump(tester, _duel(_player('kingslayer_x')));

    expect(_track(tester).width, greaterThan(100));
    expect(_track(tester).height, 8);
    expect(_fill(tester).width, 0);
  });

  testWidgets('the progress bar is full once the opponent has solved it', (
    tester,
  ) async {
    await _pump(tester, _duel(_player('kingslayer_x', solved: 1)));

    expect(_fill(tester).width, _track(tester).width);
    expect(_fill(tester).height, 8);
  });

  testWidgets('the progress bar is full once the opponent is out', (
    tester,
  ) async {
    await _pump(tester, _duel(_player('kingslayer_x', misses: 1)));

    expect(_fill(tester).width, _track(tester).width);
  });

  testWidgets('a duel with nobody seated yet still draws an empty bar', (
    tester,
  ) async {
    final now = DateTime(2026, 8, 1, 10);

    await _pump(
      tester,
      PuzzleSession(
        id: 'abc123',
        mode: .duel,
        status: .matching,
        stake: 10,
        pot: 20,
        seats: 2,
        serverNow: now,
        players: [_player('winged004', isYou: true)],
      ),
    );

    expect(find.byType(TitleBadge), findsNothing);
    expect(_fill(tester).width, 0);
    expect(_track(tester).width, greaterThan(100));
  });

  group('wire', () {
    Map<String, dynamic> playerJson({int? rating, String? title}) => {
      'nickname': 'kingslayer_x',
      'score': 0,
      'solved': 0,
      'misses': 0,
      'combo': 0,
      'outcome': 'PENDING',
      'payout': 0,
      'isYou': false,
      'rating': ?rating,
      'title': ?title,
    };

    PuzzleSession sessionFrom(Map<String, dynamic> player) =>
        puzzleSessionModelToEntity(
          PuzzleSessionModel.fromJson({
            'id': 'abc123',
            'mode': 'DUEL',
            'status': 'RUNNING',
            'stake': 10,
            'pot': 20,
            'seats': 2,
            'serverNow': 1767261600000,
            'players': [player],
          }),
        );

    test('a session player’s rating and title are read off the wire', () {
      final player = sessionFrom(
        playerJson(rating: 1720, title: 'FM'),
      ).players.single;

      expect(player.rating, 1720);
      expect(player.title, 'FM');
    });

    test('a payload from a server that predates them reads as null', () {
      final player = sessionFrom(playerJson()).players.single;

      expect(player.rating, isNull);
      expect(player.title, isNull);
    });

    PuzzleSessionStompModel broadcast({int? rating, String? title}) =>
        PuzzleSessionStompModel.fromJson({
          'id': 'abc123',
          'mode': 'DUEL',
          'status': 'RUNNING',
          'seats': 2,
          'seatsTaken': 2,
          'serverNow': 1767261600000,
          'players': [
            {
              'nickname': 'winged004',
              'score': 0,
              'solved': 0,
              'misses': 0,
              'isDone': false,
            },
            {
              'nickname': 'kingslayer_x',
              'score': 3,
              'solved': 1,
              'misses': 0,
              'isDone': true,
              'rating': ?rating,
              'title': ?title,
            },
          ],
        });

    PuzzlePlayer opponentOf(PuzzleSession session) =>
        session.players.firstWhere((p) => !p.isYou);

    test('a broadcast carries the opponent’s rating and title', () {
      final folded = puzzleStompModelToSession(
        broadcast(rating: 1730, title: 'IM'),
        _duel(_player('kingslayer_x', rating: 1720, title: 'FM')),
      );

      expect(opponentOf(folded).rating, 1730);
      expect(opponentOf(folded).title, 'IM');
      expect(opponentOf(folded).solved, 1);
    });

    test(
      'a broadcast without them keeps what the REST session said, so the badge does not flicker off',
      () {
        final folded = puzzleStompModelToSession(
          broadcast(),
          _duel(_player('kingslayer_x', rating: 1720, title: 'FM')),
        );

        expect(opponentOf(folded).rating, 1720);
        expect(opponentOf(folded).title, 'FM');
        expect(folded.you?.rating, 1480);
      },
    );
  });

  testWidgets('VS and the opponent bar wear the duel accent, not gold', (
    tester,
  ) async {
    await _pump(tester, _duel(_player('kingslayer_x', solved: 1)));

    final vs = tester.widget<Text>(find.text('VS'));
    final fill = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byKey(DuelRail.opponentProgressFillKey),
        matching: find.byType(ColoredBox),
      ),
    );

    expect(PuzzleMode.duel.accent, Palette.bet1);
    expect(vs.style?.color, PuzzleMode.duel.accent);
    expect(fill.color, PuzzleMode.duel.accent);
  });
}

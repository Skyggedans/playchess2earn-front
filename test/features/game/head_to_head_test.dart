// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/data/mappers/head_to_head_mapper.dart';
import 'package:playchess2earn/src/features/game/data/models/head_to_head_model.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/head_to_head.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/head_to_head_anchor.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _gameId = 'g1';

final _l10n = AppLocale.en.buildSync().game.h2h;

GameState _game({bool isSeated = true}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  timersUpdatedAt: DateTime.now(),
  ownSide: .white,
  currentSide: .white,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  status: .inProgress,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    whitePlayer: const User(id: 1, nickname: 'you'),
    blackPlayer: isSeated ? const User(id: 2, nickname: 'qwerty56') : null,
  ),
);

HeadToHead _record({
  double whiteScore = 0,
  double blackScore = 0,
  int? matchWhiteScore,
  int? matchBlackScore,
  int boards = 0,
  List<HeadToHeadRound> rounds = const [],
}) => HeadToHead(
  whiteNickname: 'you',
  blackNickname: 'qwerty56',
  whiteScore: whiteScore,
  blackScore: blackScore,
  matchWhiteScore: matchWhiteScore,
  matchBlackScore: matchBlackScore,
  boards: boards,
  rounds: rounds,
);

/// A round of the watched match as `GET /game/{id}/rounds` has it.
GameRound _played(
  int number, {
  required String white,
  required String black,
  GameSide? winner,
  GameStatus status = .resigned,
  bool isAnnulled = false,
}) => GameRound(
  number: number,
  status: winner == null && status == .resigned ? .drawn : status,
  winnerSide: winner,
  whitePlayerNickname: white,
  blackPlayerNickname: black,
  isAnnulled: isAnnulled,
);

/// The text of every cell in the panel row [key] names, left to right.
List<String> _rowTexts(WidgetTester tester, Key key) => tester
    .widgetList<Text>(
      find.descendant(of: find.byKey(key), matching: find.byType(Text)),
    )
    .map((text) => text.data ?? '')
    .toList();

Future<void> _open(
  WidgetTester tester, {
  required HeadToHead record,
  GameState? gameState,
  bool isFinished = false,
  List<GameRound> matchRounds = const [],
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final game = gameState ?? _game();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        headToHeadProvider(_gameId).overrideWith((ref) async => record),
        gameRoundsProvider(_gameId).overrideWith((ref) async => matchRounds),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: HeadToHeadAnchor(
              gameId: _gameId,
              gameState: game,
              isFinished: isFinished,
              child: const Text('0 – 1'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  test('both totals and the annulled mark come off the wire', () {
    final record = headToHeadModelToHeadToHead(
      HeadToHeadModel.fromJson({
        'whiteNickname': 'alice',
        'blackNickname': 'bob',
        'whiteScore': 2.0,
        'blackScore': 1.0,
        'matchWhiteScore': 1,
        'matchBlackScore': 0,
        'boards': 4,
        'rounds': [
          {
            'gameId': 'g1',
            'roundNumber': 1,
            'whiteScore': 1.0,
            'annulled': true,
          },
        ],
      }),
    );

    expect(record.matchWhiteScore, 1);
    expect(record.matchBlackScore, 0);
    expect(record.rounds.single.isAnnulled, isTrue);
  });

  testWidgets('the record opens while the game is still being played', (
    tester,
  ) async {
    await _open(
      tester,
      record: _record(
        whiteScore: 12.5,
        blackScore: 29.5,
        boards: 42,
        rounds: [
          const HeadToHeadRound(
            gameId: 'past',
            roundNumber: 1,
            whiteScore: 1,
            whiteRatingAfter: 1163,
            whiteRatingDelta: 12,
            blackRatingAfter: 1269,
            blackRatingDelta: -12,
          ),
        ],
      ),
    );

    // The chip carries the dropdown affordance rather than standing inert.
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pumpAndSettle();

    expect(find.text('1163'), findsOneWidget);
    expect(find.text('1269'), findsOneWidget);
  });

  testWidgets(
    'GR-SCORE-10: both totals are wins, whole numbers, and a drawn board adds to neither',
    (tester) async {
      await _open(
        tester,
        isFinished: true,
        record: _record(
          whiteScore: 12,
          blackScore: 29,
          matchWhiteScore: 1,
          matchBlackScore: 0,
          boards: 42,
        ),
        matchRounds: [
          _played(1, white: 'you', black: 'qwerty56', winner: .white),
          _played(2, white: 'you', black: 'qwerty56'),
        ],
      );

      await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
      await tester.pumpAndSettle();

      expect(_rowTexts(tester, const ValueKey('h2h-total-match')), [
        _l10n.thisMatch,
        '1',
        '–',
        '0',
      ]);
      expect(_rowTexts(tester, const ValueKey('h2h-total-all')), [
        _l10n.allMeetings,
        '12',
        '–',
        '29',
      ]);
      // The drawn board is still listed as one, half a point a side.
      expect(_rowTexts(tester, const ValueKey('h2h-match-round-2')), [
        '#2',
        '½',
        '½',
      ]);
    },
  );

  testWidgets(
    'GR-SCORE-11: an annulled round stays listed with its mark, and counts in neither total',
    (tester) async {
      await _open(
        tester,
        isFinished: true,
        record: _record(
          whiteScore: 0,
          blackScore: 1,
          matchWhiteScore: 0,
          matchBlackScore: 1,
          boards: 2,
          rounds: [
            const HeadToHeadRound(
              gameId: _gameId,
              roundNumber: 1,
              whiteScore: 1,
              isAnnulled: true,
            ),
          ],
        ),
        matchRounds: [
          _played(
            1,
            white: 'you',
            black: 'qwerty56',
            winner: .white,
            isAnnulled: true,
          ),
          _played(2, white: 'qwerty56', black: 'you', winner: .white),
        ],
      );

      await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
      await tester.pumpAndSettle();

      expect(_rowTexts(tester, const ValueKey('h2h-match-round-1')), [
        '#1',
        _l10n.annulled,
        '1',
        '0',
      ]);
      // The same board among all the meetings, marked there too.
      expect(find.text(_l10n.annulled), findsNWidgets(2));
      expect(_rowTexts(tester, const ValueKey('h2h-total-match')), [
        _l10n.thisMatch,
        '0',
        '–',
        '1',
      ]);
    },
  );

  testWidgets(
    'a round played with the colours the other way round is scored under the right name',
    (tester) async {
      // Every rematch swaps the colours (EG-501): the header names the seats
      // now, and qwerty56 won round 1 as white — from the black seat now.
      await _open(
        tester,
        isFinished: true,
        record: _record(matchWhiteScore: 0, matchBlackScore: 1, boards: 2),
        matchRounds: [
          _played(1, white: 'qwerty56', black: 'you', winner: .white),
          _played(2, white: 'you', black: 'qwerty56'),
        ],
      );

      await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
      await tester.pumpAndSettle();

      expect(_rowTexts(tester, const ValueKey('h2h-match-round-1')), [
        '#1',
        '0',
        '1',
      ]);
    },
  );

  testWidgets('a voided round reads as no result, not as a draw', (
    tester,
  ) async {
    await _open(
      tester,
      isFinished: true,
      record: _record(matchWhiteScore: 1, matchBlackScore: 0, boards: 1),
      matchRounds: [
        _played(1, white: 'you', black: 'qwerty56', winner: .white),
        _played(2, white: 'qwerty56', black: 'you', status: .aborted),
      ],
    );

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pumpAndSettle();

    expect(_rowTexts(tester, const ValueKey('h2h-match-round-2')), [
      '#2',
      '—',
      '—',
    ]);
  });

  testWidgets('a server that sends no match total shows no match row', (
    tester,
  ) async {
    await _open(tester, record: _record(whiteScore: 3, blackScore: 2));

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('h2h-total-match')), findsNothing);
    expect(_rowTexts(tester, const ValueKey('h2h-total-all')), [
      _l10n.allMeetings,
      '3',
      '–',
      '2',
    ]);
  });

  testWidgets('deltas are signed, not the old hardcoded plus-or-minus zero', (
    tester,
  ) async {
    await _open(
      tester,
      record: _record(
        boards: 2,
        rounds: [
          const HeadToHeadRound(
            gameId: 'a',
            roundNumber: 1,
            whiteScore: 1,
            whiteRatingDelta: 12,
            blackRatingDelta: -12,
          ),
          const HeadToHeadRound(
            gameId: 'b',
            roundNumber: 1,
            whiteScore: 0,
            whiteRatingDelta: -8,
            blackRatingDelta: 8,
          ),
        ],
      ),
    );

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pumpAndSettle();

    expect(find.text('+12'), findsOneWidget);
    expect(find.text('-12'), findsOneWidget);
    expect(find.text('-8'), findsOneWidget);
    expect(find.text('+8'), findsOneWidget);
    expect(find.text('±0'), findsNothing);
  });

  testWidgets('a board with no rating recorded shows a dash, not a number', (
    tester,
  ) async {
    await _open(
      tester,
      record: _record(
        boards: 1,
        rounds: [
          const HeadToHeadRound(gameId: 'a', roundNumber: 1, whiteScore: 0.5),
        ],
      ),
    );

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pumpAndSettle();

    expect(find.text('—'), findsNWidgets(2));
    expect(find.text('½'), findsNWidgets(2));
  });

  testWidgets('a pair that has never met says so', (tester) async {
    await _open(tester, record: _record());

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pumpAndSettle();

    expect(find.text(_l10n.empty), findsOneWidget);
  });

  testWidgets('an empty seat has no pairing, so the chip stays plain', (
    tester,
  ) async {
    await _open(tester, record: _record(), gameState: _game(isSeated: false));

    expect(find.byIcon(Icons.keyboard_arrow_down), findsNothing);
    expect(find.text('0 – 1'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/head_to_head.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/head_to_head_anchor.dart';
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
  int boards = 0,
  List<HeadToHeadRound> rounds = const [],
}) => HeadToHead(
  whiteNickname: 'you',
  blackNickname: 'qwerty56',
  whiteScore: whiteScore,
  blackScore: blackScore,
  boards: boards,
  rounds: rounds,
);

Future<void> _open(
  WidgetTester tester, {
  required HeadToHead record,
  GameState? gameState,
  bool isFinished = false,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final game = gameState ?? _game();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        headToHeadProvider(_gameId).overrideWith((ref) async => record),
        gameRoundsProvider(_gameId).overrideWith((ref) async => const []),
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

  testWidgets('a draw makes the score fractional, and a whole one stays whole', (
    tester,
  ) async {
    await _open(
      tester,
      record: _record(whiteScore: 12.5, blackScore: 29, boards: 42),
    );

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pumpAndSettle();

    expect(find.text('12.5'), findsOneWidget);
    expect(find.text('29'), findsOneWidget);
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
    await _open(
      tester,
      record: _record(),
      gameState: _game(isSeated: false),
    );

    expect(find.byIcon(Icons.keyboard_arrow_down), findsNothing);
    expect(find.text('0 – 1'), findsOneWidget);
  });
}

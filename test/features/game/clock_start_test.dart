// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/info_bar_block.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/follow.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/follows.dart';

import '../../support/patrol_config.dart';

const _gameId = 'g1';

const _e4 = Move(number: 1, from: 'e2', to: 'e4', san: 'e4', uci: 'e2e4');
const _e5 = Move(number: 1, from: 'e7', to: 'e5', san: 'e5', uci: 'e7e5');

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

class _StubSpectatorsFeed extends SpectatorsFeed {
  @override
  Stream<GameAudience> build(String gameId) =>
      Stream.value(const GameAudience());
}

/// A 5+0 board whose last frame landed 90 s ago, so a clock that IS running
/// reads 03:2x/03:30 and one that is NOT still reads the full 05:00.
GameState _game({
  required GameStatus status,
  required IList<Move> history,
  GameSide currentSide = .white,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now().subtract(const Duration(seconds: 90)),
  ownSide: .white,
  currentSide: currentSide,
  status: status,
  history: history,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'them',
  whitePlayerTime: const Duration(minutes: 5),
  blackPlayerTime: const Duration(minutes: 5),
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    recordable: false,
    whitePlayer: const User(id: 1, nickname: 'you', rating: 1600),
    blackPlayer: const User(id: 2, nickname: 'them', rating: 1600),
  ),
);

/// The info bar over [gameState], a second into its life. A clock screen:
/// the plates tick every 500 ms, so nothing here may wait for a settle.
Future<PatrolTester> _pump(WidgetTester tester, GameState gameState) async {
  final $ = PatrolTester(tester: tester, config: clockScreenConfig);

  tester.view.physicalSize = const Size(1600, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await $.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState)),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) => Stream.value(const GamePresence(gameId: _gameId)),
        ),
        spectatorsFeedProvider(_gameId).overrideWith(_StubSpectatorsFeed.new),
        followCountsProvider(1).overrideWith(
          (ref) async => const FollowCounts(followers: 0, following: 0),
        ),
        followCountsProvider(2).overrideWith(
          (ref) async => const FollowCounts(followers: 0, following: 0),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: InfoBarBlock(gameId: _gameId)),
        ),
      ),
    ),
  );

  await $.pump();
  // Past the 500 ms tick, so a running clock has re-read the wall clock.
  await $.pump(const Duration(milliseconds: 700));

  return $;
}

/// A clock plate that has been counting down from 05:00 for ~90 s. The exact
/// second depends on how long the pump took, so match the minute only.
final _running = find.byWidgetPredicate(
  (widget) => widget is Text && (widget.data ?? '').startsWith('03:'),
);

void main() {
  // The server deducts nothing until both sides have moved (GameService
  // .updatePlayerTimes: moves.size >= 2) and arms no deadline while the game
  // is still START. A clock that ticked before that showed time the player
  // was not losing, then jumped back up on black's first move.
  testWidgets('no clock runs before white has moved', (tester) async {
    final $ = await _pump(
      tester,
      _game(status: .started, history: const IListConst([])),
    );

    expect($('05:00'), findsNWidgets(2));
    expect($(_running), findsNothing);
  });

  testWidgets(
    "GR-CLOCK-01: black's clock waits for black's own first move too",
    (tester) async {
      final $ = await _pump(
        tester,
        _game(
          status: .started,
          history: const IListConst([_e4]),
          currentSide: .black,
        ),
      );

      expect($('05:00'), findsNWidgets(2));
      expect($(_running), findsNothing);
    },
  );

  testWidgets(
    'GR-CLOCK-02: once both have moved, the side to move is on the clock',
    (tester) async {
      final $ = await _pump(
        tester,
        _game(status: .inProgress, history: const IListConst([_e4, _e5])),
      );

      expect($(_running), findsOneWidget);
      expect($('05:00'), findsOneWidget);
    },
  );
}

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
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_controls.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _gameId = 'g1';

final _l10n = AppLocale.en.buildSync().game.drawOffer;

const _me = User(id: 1, nickname: 'you');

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

GameState _game({
  GameStatus status = .drawOffered,
  String? offerNickname = 'qwerty56',
  bool isSpectator = false,
  num bet = 10,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  timersUpdatedAt: DateTime.now(),
  ownSide: .white,
  currentSide: .white,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  whitePlayerTime: const Duration(minutes: 5),
  blackPlayerTime: const Duration(minutes: 5),
  offerNickname: offerNickname,
  // The live board reads the position straight off the frame.
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  fullMoves: 6,
  status: status,
  isSpectator: isSpectator,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    // The desktop tier mounts the video panel, which wants a LiveKit session
    // this test has no business standing up.
    recordable: false,
    bet: Money.fromNum(bet, isoCode: 'USDT'),
    whitePlayer: const User(id: 1, nickname: 'you'),
    blackPlayer: const User(id: 2, nickname: 'qwerty56'),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required GameState gameState,
  User? user = _me,
}) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => user),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState)),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) => Stream.value(const GamePresence(gameId: _gameId)),
        ),
        spectatorsFeedProvider(
          _gameId,
        ).overrideWith(() => _StubSpectatorsFeed()),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    ),
  );

  // Two frames: the first resolves the signed-in user, whose nickname decides
  // which side of the offer this client is on.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// The draw button specifically — the action bar has more than one TextButton
/// on it now that time can be given away.
final _halfButton = find.ancestor(
  of: find.text('½'),
  matching: find.byType(TextButton),
);

void main() {
  testWidgets('the offer covers the board instead of hiding in the move card', (
    tester,
  ) async {
    await _pump(tester, const GamePage(gameId: _gameId), gameState: _game());

    expect(find.text(_l10n.title(nickname: 'qwerty56')), findsOneWidget);
    expect(find.text(_l10n.accept), findsOneWidget);
    expect(find.text(_l10n.decline), findsOneWidget);
  });

  testWidgets('a staked draw says the stake comes back, not that it is split', (
    tester,
  ) async {
    await _pump(tester, const GamePage(gameId: _gameId), gameState: _game());

    expect(find.textContaining('Both stakes come back'), findsOneWidget);
  });

  testWidgets('a casual board says nothing about money', (tester) async {
    await _pump(
      tester,
      const GamePage(gameId: _gameId),
      gameState: _game(bet: 0),
    );

    expect(find.text(_l10n.title(nickname: 'qwerty56')), findsOneWidget);
    expect(find.textContaining('Both stakes come back'), findsNothing);
  });

  testWidgets('the sender sees their offer standing, with a way back', (
    tester,
  ) async {
    await _pump(
      tester,
      const GamePage(gameId: _gameId),
      gameState: _game(offerNickname: 'you'),
    );

    expect(find.text(_l10n.sentTitle), findsOneWidget);
    expect(find.text(_l10n.sentSubtitle(nickname: 'qwerty56')), findsOneWidget);
    expect(find.text(_l10n.withdraw), findsOneWidget);
    expect(find.text(_l10n.accept), findsNothing);
  });

  testWidgets('GR-INTER-07: a spectator has no offer to answer', (
    tester,
  ) async {
    await _pump(
      tester,
      const GamePage(gameId: _gameId),
      gameState: _game(isSpectator: true),
      user: null,
    );

    expect(find.text(_l10n.title(nickname: 'qwerty56')), findsNothing);
    expect(find.text(_l10n.accept), findsNothing);
  });

  testWidgets(
    'GR-INTER-04: the half button is locked while an offer is on the table',
    (tester) async {
      await _pump(
        tester,
        const GameControls(gameId: _gameId),
        gameState: _game(offerNickname: 'you'),
      );

      expect(tester.widget<TextButton>(_halfButton).onPressed, isNull);
    },
  );

  testWidgets('with no offer pending the half button sends one', (
    tester,
  ) async {
    await _pump(
      tester,
      const GameControls(gameId: _gameId),
      gameState: _game(status: .inProgress, offerNickname: null),
    );

    expect(tester.widget<TextButton>(_halfButton).onPressed, isNotNull);
  });
}

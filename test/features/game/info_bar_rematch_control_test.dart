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
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/info_bar_block.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/follow.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/follows.dart';

const _gameId = 'g1';

final _l10n = AppLocale.en.buildSync().game;

const _me = User(id: 1, nickname: 'you', rating: 1600);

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

GameState _finished({
  GameStatus status = .drawn,
  bool rematchOffered = false,
  String? offerNickname,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 16, 17, 35),
  ownSide: .white,
  status: status,
  rematchOffered: rematchOffered,
  offerNickname: offerNickname,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'them',
  whitePlayerTime: const Duration(minutes: 5),
  blackPlayerTime: const Duration(minutes: 5),
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    recordable: false,
    whitePlayer: _me,
    blackPlayer: const User(id: 2, nickname: 'them', rating: 1600),
  ),
);

Future<void> _pump(WidgetTester tester, GameState gameState) async {
  tester.view.physicalSize = const Size(1600, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _me),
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

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  // The bar's finished-phase control always sent OFFER. With an offer
  // standing the server answers OFFER_ALREADY_SENT, so the one button the
  // player still had after closing the result card did nothing useful.
  testWidgets('with no offer standing, the button offers', (tester) async {
    await _pump(tester, _finished());

    expect(find.text(_l10n.rematch), findsOneWidget);
  });

  testWidgets("the opponent's offer turns the button into Accept", (
    tester,
  ) async {
    await _pump(tester, _finished(rematchOffered: true, offerNickname: 'them'));

    expect(find.text(_l10n.rematchAccept), findsOneWidget);
    expect(find.text(_l10n.rematch), findsNothing);
  });

  testWidgets('GR-INTER-03: my own offer turns the button into Withdraw', (
    tester,
  ) async {
    await _pump(tester, _finished(rematchOffered: true, offerNickname: 'you'));

    expect(find.text(_l10n.rematchWithdraw), findsOneWidget);
    expect(find.text(_l10n.rematch), findsNothing);
  });

  testWidgets('GR-ROUND-02: an aborted board has no rematch to offer', (
    tester,
  ) async {
    // The abort already refunded and took its commission; the server refuses
    // a rematch there and the result card offers a new game instead.
    await _pump(tester, _finished(status: .aborted));

    expect(find.text(_l10n.rematch), findsNothing);
  });
}

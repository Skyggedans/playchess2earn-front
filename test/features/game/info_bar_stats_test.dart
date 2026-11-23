import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/info_bar_block.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/follow.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/follows.dart';

const _gameId = 'g1';

final _l10n = AppLocale.en.buildSync().game.infoBar;

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

class _StubSpectatorsFeed extends SpectatorsFeed {
  _StubSpectatorsFeed(this._count);

  final int _count;

  @override
  Stream<GameAudience> build(String gameId) => Stream.value(
    GameAudience(
      viewers: _count,
      spectators: IList(
        List.generate(
          _count,
          (index) => Spectator(
            userId: 100 + index,
            nickname: 'watcher$index',
            rating: 1500,
          ),
        ),
      ),
    ),
  );
}

GameState _game({
  num bet = 10,
  int? whiteRating = 1637,
  bool isSeated = true,
  int? rakeBps,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  settlementRakeBps: rakeBps,
  timersUpdatedAt: DateTime.now(),
  ownSide: .white,
  currentSide: .white,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  whitePlayerTime: const Duration(minutes: 5),
  blackPlayerTime: const Duration(minutes: 5),
  status: .inProgress,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    recordable: false,
    bet: Money.fromNum(bet, isoCode: 'USDT'),
    whitePlayer: User(id: 1, nickname: 'you', rating: whiteRating),
    blackPlayer: isSeated
        ? const User(id: 2, nickname: 'qwerty56', rating: 1720)
        : null,
  ),
);

Future<void> _pumpAt(
  WidgetTester tester,
  double width, {
  GameState? gameState,
  int spectators = 6,
}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState ?? _game())),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) => Stream.value(const GamePresence(gameId: _gameId)),
        ),
        spectatorsFeedProvider(
          _gameId,
        ).overrideWith(() => _StubSpectatorsFeed(spectators)),
        followCountsProvider(1).overrideWith(
          (ref) async => const FollowCounts(followers: 200, following: 4),
        ),
        followCountsProvider(2).overrideWith(
          (ref) async => const FollowCounts(followers: 112, following: 9),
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
  testWidgets('the stats zone carries all three tiles, not just spectators', (
    tester,
  ) async {
    await _pumpAt(tester, 1600);

    expect(find.text(_l10n.prizePool), findsOneWidget);
    expect(find.text(_l10n.spectators), findsOneWidget);
    expect(find.text(_l10n.followers), findsOneWidget);
  });

  testWidgets('the prize pool is both stakes, and followers are both players', (
    tester,
  ) async {
    await _pumpAt(tester, 1600);

    // No rate on the frame, so the gross pot is the honest answer.
    expect(find.text('20'), findsOneWidget);
    expect(find.text('312'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
  });

  testWidgets('the prize tile quotes what the winner actually takes', (
    tester,
  ) async {
    await _pumpAt(tester, 1600, gameState: _game(rakeBps: 500));

    // The number a player checks while deciding whether to keep playing had
    // been the only one of the three the game quotes that ignored the rake.
    // The rake is 5% of one stake, so the pot of 20 pays 19.50.
    expect(find.text('19.50'), findsOneWidget);
    expect(find.text('20'), findsNothing);
  });

  testWidgets('a casual board has no pot to show', (tester) async {
    await _pumpAt(tester, 1600, gameState: _game(bet: 0));

    expect(find.text(_l10n.prizePool), findsNothing);
    expect(find.text(_l10n.spectators), findsOneWidget);
  });

  testWidgets('the pot names the stake behind it', (tester) async {
    await _pumpAt(tester, 1600);

    expect(find.byTooltip(_l10n.stakeEach(amount: '10')), findsOneWidget);
  });

  testWidgets('an unrated player gets a dash, not an invented 1500', (
    tester,
  ) async {
    await _pumpAt(tester, 1600, gameState: _game(whiteRating: null));

    expect(find.text('1500'), findsNothing);
    expect(find.text('—'), findsWidgets);
  });

  testWidgets('a bar without the room keeps the spectator count alone', (
    tester,
  ) async {
    // Narrower than the rung: the plaques need the width more, and the compact
    // bar below 1180 carries the full strip anyway.
    await _pumpAt(tester, 1360);

    expect(tester.takeException(), isNull);
    expect(find.text(_l10n.spectators), findsOneWidget);
    expect(find.text(_l10n.prizePool), findsNothing);
    expect(find.text(_l10n.followers), findsNothing);
  });

  testWidgets('the compact bar has the stats too, as chips in its top row', (
    tester,
  ) async {
    await _pumpAt(tester, Breakpoints.wide - 100);

    // The words are the chips' tooltips; a row of their own pushed the board
    // down by a whole row (EG-799).
    expect(find.byTooltip(RegExp(_l10n.prizePool)), findsOneWidget);
    expect(find.byTooltip(_l10n.followers), findsOneWidget);
    expect(find.byTooltip(_l10n.spectators), findsOneWidget);
    expect(find.text('312'), findsOneWidget);
  });
}

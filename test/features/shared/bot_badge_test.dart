import 'dart:math' as math;

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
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
import 'package:playchess2earn/src/features/game/presentation/blocks/info_bar_block.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/enums/live_card_density.dart';
import 'package:playchess2earn/src/features/running_games/presentation/widgets/live_game_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/follow.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/follows.dart';
import 'package:playchess2earn/src/features/watch/presentation/blocks/featured_game.dart';

const _gameId = 'g1';
const _bot = 'Computer · Medium';

/// A bot is always visibly the computer (EG-883): a small BOT chip with a
/// robot glyph sits beside its nickname wherever the board is drawn — the
/// game page's player strips in both layouts, the live cards and the Watch
/// hero board — and never beside a human's.
void main() {
  final l10n = t.common.bot;

  group('the chip', () {
    testWidgets('says BOT beside a robot glyph, at a readable size', (
      tester,
    ) async {
      await _pumpBare(tester, const BotBadge());

      expect(find.text(l10n.badge), findsOneWidget);
      expect(find.byIcon(Icons.smart_toy_rounded), findsOneWidget);
      _expectVisible(tester, find.byType(BotBadge));
      expect(
        tester.getSize(find.byIcon(Icons.smart_toy_rounded)).height,
        greaterThanOrEqualTo(10),
      );
    });

    testWidgets('names the computer to a screen reader', (tester) async {
      await _pumpBare(tester, const BotBadge());

      expect(find.bySemanticsLabel(l10n.tooltip), findsOneWidget);
    });
  });

  group('the game page strips', () {
    // The wide bar's plates, and the compact layouts' strip at the board —
    // the same plate the compact bar stacks.
    for (final (label, width, isAtBoard) in [
      ('wide', 1600.0, false),
      ('compact', 900.0, true),
    ]) {
      testWidgets('the $label strip marks the computer and only the computer', (
        tester,
      ) async {
        await _pumpInfoBar(tester, width, isAtBoard: isAtBoard);

        expect(find.byType(BotBadge), findsOneWidget);
        _expectVisible(tester, find.byType(BotBadge));
        _expectBeside(tester, find.byType(BotBadge), find.text(_bot).first);
      });

      testWidgets('the $label strip draws no chip between two humans', (
        tester,
      ) async {
        await _pumpInfoBar(
          tester,
          width,
          isAtBoard: isAtBoard,
          isBotGame: false,
        );

        expect(find.byType(BotBadge), findsNothing);
      });
    }
  });

  group('the live card', () {
    for (final density in LiveCardDensity.values) {
      testWidgets(
        'the ${density.name} card marks the computer from the snapshot',
        (tester) async {
          await _pumpLiveCard(tester, density);

          expect(find.byType(BotBadge), findsOneWidget);
          _expectVisible(tester, find.byType(BotBadge));
          _expectBeside(tester, find.byType(BotBadge), find.text(_bot));
        },
      );
    }

    testWidgets('a per-game frame without the flag keeps the chip', (
      tester,
    ) async {
      await _pumpLiveCard(
        tester,
        .feed,
        live: _liveSnapshot.copyWith(blackIsBot: false),
      );

      expect(find.byType(BotBadge), findsOneWidget);
    });

    testWidgets('two humans carry no chip', (tester) async {
      await _pumpLiveCard(
        tester,
        .feed,
        snapshot: _liveSnapshot.copyWith(blackIsBot: false),
      );

      expect(find.byType(BotBadge), findsNothing);
    });
  });

  testWidgets('the Watch hero board marks the computer', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [currentUserProvider.overrideWith((ref) async => null)],
        child: _App(
          child: SingleChildScrollView(
            child: FeaturedGame(state: _liveSnapshot),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(BotBadge), findsOneWidget);
    _expectVisible(tester, find.byType(BotBadge));
    _expectBeside(tester, find.byType(BotBadge), find.text(_bot));
  });
}

void _expectVisible(WidgetTester tester, Finder finder) {
  final size = tester.getSize(finder);

  expect(size.width, greaterThan(16));
  expect(size.height, greaterThanOrEqualTo(12));
}

/// The chip sits on the nickname's line, right beside it.
void _expectBeside(WidgetTester tester, Finder badge, Finder name) {
  final badgeRect = tester.getRect(badge);
  final nameRect = tester.getRect(name);

  expect(badgeRect.center.dy, closeTo(nameRect.center.dy, nameRect.height));
  // Either side of it: the right-hand plate of the wide bar runs
  // right-to-left, so its chip sits on the name's left.
  final gap = math.max(
    badgeRect.left - nameRect.right,
    nameRect.left - badgeRect.right,
  );

  expect(
    gap,
    allOf(greaterThanOrEqualTo(0), lessThan(24)),
    reason: 'the chip belongs to the nickname it follows',
  );
}

class _App extends StatelessWidget {
  const _App({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(body: child),
      ),
    );
  }
}

Future<void> _pumpBare(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(_App(child: Center(child: child)));
}

final _liveSnapshot = GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 12, 8),
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  whitePlayerNickname: 'angryswan732',
  blackPlayerNickname: _bot,
  whitePlayerTime: const Duration(minutes: 6, seconds: 5),
  blackPlayerTime: const Duration(minutes: 7, seconds: 42),
  currentSide: .white,
  blackIsBot: true,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    bet: Money.fromNum(0, isoCode: 'USDT'),
    whitePlayer: const User(id: 1, nickname: 'angryswan732'),
    blackPlayer: const User(id: 9, nickname: _bot),
  ),
);

Future<void> _pumpLiveCard(
  WidgetTester tester,
  LiveCardDensity density, {
  GameState? snapshot,
  GameState? live,
}) async {
  final card = snapshot ?? _liveSnapshot;

  tester.view.physicalSize = const Size(420, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        liveGameStateProvider(
          _gameId,
        ).overrideWith((ref) => Stream.value(live ?? card)),
      ],
      child: _App(
        child: SizedBox(
          width: 320,
          child: LiveGameCard(snapshot: card, density: density),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

class _StubSpectatorsFeed extends SpectatorsFeed {
  @override
  Stream<GameAudience> build(String gameId) =>
      Stream.value(const GameAudience(viewers: 0, spectators: IListConst([])));
}

/// The signed-in player's game against the computer, which plays black — the
/// bot's seat says so on its user, as the game page's lobby record carries it.
GameState _infoBarGame({required bool isBotGame}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  timersUpdatedAt: DateTime.now(),
  ownSide: .white,
  currentSide: .white,
  whitePlayerNickname: 'you',
  blackPlayerNickname: _bot,
  whitePlayerTime: const Duration(minutes: 5),
  blackPlayerTime: const Duration(minutes: 5),
  status: .inProgress,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    recordable: false,
    bet: Money.fromNum(0, isoCode: 'USDT'),
    whitePlayer: const User(id: 1, nickname: 'you', rating: 1500),
    blackPlayer: User(id: 9, nickname: _bot, rating: 1500, isBot: isBotGame),
  ),
);

Future<void> _pumpInfoBar(
  WidgetTester tester,
  double width, {
  required bool isAtBoard,
  bool isBotGame = true,
}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(_gameId).overrideWith(
          () => _StubGameStateFeed(_infoBarGame(isBotGame: isBotGame)),
        ),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) => Stream.value(const GamePresence(gameId: _gameId)),
        ),
        spectatorsFeedProvider(_gameId).overrideWith(_StubSpectatorsFeed.new),
        followCountsProvider(1).overrideWith(
          (ref) async => const FollowCounts(followers: 0, following: 0),
        ),
        followCountsProvider(9).overrideWith(
          (ref) async => const FollowCounts(followers: 0, following: 0),
        ),
      ],
      child: _App(
        child: isAtBoard
            ? const Column(
                children: [
                  BoardPlayerStrip(gameId: _gameId, side: .black),
                  BoardPlayerStrip(gameId: _gameId, side: .white),
                ],
              )
            : const InfoBarBlock(gameId: _gameId),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

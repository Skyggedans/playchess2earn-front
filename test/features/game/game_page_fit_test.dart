import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/turn_banner.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import '../../support/bundled_fonts.dart';
import '../../support/pump_at.dart';

// On a laptop or a desktop the board is narrowed until the top of the page —
// the info bar with the clocks, then the board with its hands and the turn
// banner under it — fits the window, down to a floor below which the rest
// scrolls (EG-494). Sizes are the window's own pixels, after the app's 1.2
// zoom: the floor is 360 logical, 432 on screen.

const _gameId = 'g1';

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._variant);

  final GameVariant _variant;

  @override
  Stream<GameState> build(String gameId) => Stream.value(
    GameState(
      id: _gameId,
      receivedAt: DateTime.now(),
      timersUpdatedAt: DateTime.now(),
      ownSide: .white,
      currentSide: .white,
      whitePlayerNickname: 'you',
      blackPlayerNickname: 'qwerty56',
      whitePlayerTime: const Duration(minutes: 5),
      blackPlayerTime: const Duration(minutes: 5),
      status: .inProgress,
      isSpectator: false,
      fen: _variant == .crazyHouse
          ? 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR/PPn w KQkq - 0 1'
          : 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
      lobbyGame: Game.defaults().copyWith(
        timeLimit: .limited,
        recordable: false,
        bet: Money.fromNum(10, isoCode: 'USDT'),
        variant: _variant,
      ),
      pockets: {Piece.whitePawn: 2, Piece.blackKnight: 1}.lock,
    ),
  );
}

class _StubSpectatorsFeed extends SpectatorsFeed {
  @override
  Stream<GameAudience> build(String gameId) =>
      Stream.value(const GameAudience());
}

Future<void> _pumpAt(
  WidgetTester tester,
  Size window, {
  GameVariant variant = .classic,
  int frames = 6,
}) async {
  await pumpAtWidth(
    tester,
    window.width,
    const GamePage(gameId: _gameId),
    height: window.height,
    scope: (shell) => ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(variant)),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) => Stream.value(const GamePresence(gameId: _gameId)),
        ),
        spectatorsFeedProvider(_gameId).overrideWith(_StubSpectatorsFeed.new),
      ],
      child: shell,
    ),
  );

  // The board is fitted from what the first layouts measure.
  for (final _ in Iterable<int>.generate(frames)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Rect _board(WidgetTester tester) => tester.getRect(find.byType(BoardBlock));

double _bannerBottom(WidgetTester tester) =>
    tester.getRect(find.byType(TurnBanner)).bottom;

void main() {
  setUpAll(loadBundledFonts);

  for (final variant in [GameVariant.classic, GameVariant.crazyHouse]) {
    for (final window in [const Size(1440, 780), const Size(1920, 950)]) {
      testWidgets(
        'a ${window.width.toInt()}×${window.height.toInt()} window shows the '
        'whole $variant board column without scrolling',
        (tester) async {
          await _pumpAt(tester, window, variant: variant);

          expect(tester.takeException(), isNull);
          expect(_bannerBottom(tester), lessThanOrEqualTo(window.height));
          expect(_board(tester).width, greaterThanOrEqualTo(432 - 1));

          if (variant == .crazyHouse) {
            expect(
              tester
                  .getRect(find.byKey(E2eKeys.pocketSlot('white', 'pawn')))
                  .bottom,
              lessThanOrEqualTo(window.height),
            );
          }
        },
      );
    }
  }

  testWidgets('a board is fitted in one step, not shrunk frame by frame', (
    tester,
  ) async {
    // One measured layout is enough: the column grows with its width at a
    // known rate, the hands included.
    // Wide enough for the fit to land above the floor.
    await _pumpAt(
      tester,
      const Size(1920, 950),
      variant: .crazyHouse,
      frames: 0,
    );

    final widths = <double>{};

    for (final _ in Iterable<int>.generate(10)) {
      if (find.byType(BoardBlock).evaluate().isNotEmpty) {
        widths.add(_board(tester).width.roundToDouble());
      }

      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(widths, hasLength(lessThanOrEqualTo(2)));
  });

  testWidgets('a short window stops the board at the floor, and scrolls', (
    tester,
  ) async {
    const window = Size(1280, 650);

    await _pumpAt(tester, window, variant: .crazyHouse);

    expect(_board(tester).width, moreOrLessEquals(432, epsilon: 1));
    expect(_bannerBottom(tester), greaterThan(window.height));
  });

  testWidgets('a tall window leaves the board at its full width', (
    tester,
  ) async {
    await _pumpAt(tester, const Size(1440, 2400));

    final full = _board(tester).width;

    await tester.pumpWidget(const SizedBox());
    await _pumpAt(tester, const Size(1440, 1400));

    expect(_board(tester).width, full);
    expect(full, greaterThan(432));
  });

  testWidgets('a phone keeps its board as wide as the page', (tester) async {
    await _pumpAt(tester, const Size(390, 600), variant: .crazyHouse);

    final short = _board(tester).width;

    await tester.pumpWidget(const SizedBox());
    await _pumpAt(tester, const Size(390, 2400), variant: .crazyHouse);

    expect(_board(tester).width, short);
  });
}

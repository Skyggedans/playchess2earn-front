import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import '../../support/bundled_fonts.dart';

// A crazyhouse board takes two more rows — the opponent's hand above it, the
// player's below — on every tier, and every tier must still fit. Measured in
// the app's own fonts: the placeholder face runs "Crazyhouse" wider than any
// real one, past the desktop bar's budget.

const _gameId = 'g1';

class _StubGameStateFeed extends GameStateFeed {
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
      lobbyGame: Game.defaults().copyWith(
        timeLimit: .limited,
        recordable: false,
        bet: Money.fromNum(10, isoCode: 'USDT'),
        variant: .crazyHouse,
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

Future<void> _pumpAt(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(_gameId).overrideWith(_StubGameStateFeed.new),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) => Stream.value(const GamePresence(gameId: _gameId)),
        ),
        spectatorsFeedProvider(_gameId).overrideWith(_StubSpectatorsFeed.new),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: GamePage(gameId: _gameId)),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(loadBundledFonts);

  for (final (tier, width) in [
    ('the narrowest phone', 320.0),
    ('a tablet', 834.0),
    ('a laptop', 1025.0),
    ('a desktop', Breakpoints.wide + 1),
  ]) {
    testWidgets('$tier keeps both crazyhouse hands at the board', (
      tester,
    ) async {
      await _pumpAt(tester, width);

      final board = tester.getRect(find.byType(BoardBlock));
      final mine = find.byKey(E2eKeys.pocketSlot('white', 'pawn'));
      final theirs = find.byKey(E2eKeys.pocketSlot('black', 'knight'));

      expect(tester.takeException(), isNull);
      expect(tester.getCenter(mine).dy, greaterThan(board.bottom));
      expect(tester.getCenter(theirs).dy, lessThan(board.top));
      expect(tester.getRect(mine).left, greaterThanOrEqualTo(board.left));
    });
  }
}

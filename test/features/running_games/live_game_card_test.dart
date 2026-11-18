import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/enums/live_card_density.dart';
import 'package:playchess2earn/src/features/running_games/presentation/widgets/live_game_card.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

const _gameId = 'g1';

final _snapshot = GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 8, 23),
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  whitePlayerNickname: 'angryswan732',
  blackPlayerNickname: 'kingslayer_x',
  whitePlayerTime: const Duration(minutes: 6, seconds: 5),
  blackPlayerTime: const Duration(minutes: 7, seconds: 42),
  currentSide: .white,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    bet: Money.fromNum(100, isoCode: 'USDT'),
    whitePlayer: const User(id: 1, nickname: 'angryswan732', reputation: 91),
    blackPlayer: const User(id: 2, nickname: 'kingslayer_x', reputation: 88),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  LiveCardDensity density, {
  int? viewers,
  GameState? live,
  double width = 320,
}) async {
  final snapshot = _snapshot.copyWith(viewers: viewers);

  tester.view.physicalSize = const Size(420, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        liveGameStateProvider(
          _gameId,
        ).overrideWith((ref) => Stream.value(live ?? snapshot)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: width,
              child: LiveGameCard(snapshot: snapshot, density: density),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the grid card trades the live marker for the headcount', (
    tester,
  ) async {
    await _pump(tester, .grid, viewers: 1843);

    expect(find.text('1.8k'), findsOneWidget);
    expect(find.text('Live →'), findsNothing);
  });

  testWidgets('a frame with no headcount keeps the live marker', (
    tester,
  ) async {
    await _pump(tester, .grid);

    expect(find.text('Live →'), findsOneWidget);
  });

  testWidgets('the count survives a per-game frame that does not carry one', (
    tester,
  ) async {
    // The regression: only the hub's snapshot carries a headcount, and the
    // per-game topic overwrote it with nothing the moment a move landed — so
    // the count appeared and then vanished.
    await _pump(tester, .grid, viewers: 1843, live: _snapshot);

    expect(find.text('1.8k'), findsOneWidget);
  });

  testWidgets('the feed card keeps the live marker even when counted', (
    tester,
  ) async {
    await _pump(tester, .feed, viewers: 1843);

    expect(find.text('Live →'), findsOneWidget);
    expect(find.text('1.8k'), findsNothing);
  });

  testWidgets('the feed card spells the prize out', (tester) async {
    await _pump(tester, .feed);

    expect(find.text('Win '), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
    expect(find.text(' pool'), findsNothing);
    expect(find.byType(ReputationPill), findsNWidgets(2));
  });

  testWidgets('the grid card says the same thing shorter', (tester) async {
    await _pump(tester, .grid);

    expect(find.text(' pool'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
    expect(find.text('Win '), findsNothing);
    // No room for the trust pill next to a rating at 300 px.
    expect(find.byType(ReputationPill), findsNothing);
  });

  testWidgets('both densities keep the board, the players and the way in', (
    tester,
  ) async {
    for (final density in LiveCardDensity.values) {
      await _pump(tester, density);

      expect(find.text('angryswan732'), findsOneWidget);
      expect(find.text('kingslayer_x'), findsOneWidget);
      expect(find.text('Watch'), findsOneWidget);
      expect(find.text('6:05'), findsOneWidget);
    }
  });

  testWidgets(
    'a crazyhouse card shows each hand at its own edge of the board',
    (tester) async {
      // After 1.e4 d5 2.exd5 Qxd5 each side holds a pawn; the card is seen
      // from white, so black's hand goes above the board.
      await _pump(
        tester,
        .feed,
        live: _snapshot.copyWith(
          fen: 'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR/Pp w KQkq - 0 3',
          lobbyGame: _snapshot.lobbyGame!.copyWith(variant: .crazyHouse),
        ),
      );

      final board = tester.getRect(find.byType(RawBoard));

      expect(
        tester.getRect(find.byKey(E2eKeys.pocketSlot('black', 'pawn'))).bottom,
        lessThanOrEqualTo(board.top),
      );
      expect(
        tester.getRect(find.byKey(E2eKeys.pocketSlot('white', 'pawn'))).top,
        greaterThanOrEqualTo(board.bottom),
      );
    },
  );

  testWidgets("the compact grid card keeps both players' titles, even at its "
      'narrowest', (tester) async {
    final titled = _snapshot.copyWith(
      lobbyGame: _snapshot.lobbyGame!.copyWith(
        whitePlayer: _snapshot.lobbyGame!.whitePlayer!.copyWith(
          title: 'GM',
          rating: 2611,
        ),
        blackPlayer: _snapshot.lobbyGame!.blackPlayer!.copyWith(
          title: 'IM',
          rating: 2402,
        ),
      ),
    );

    await _pump(tester, .grid, live: titled, width: 300);

    expect(tester.takeException(), isNull);
    expect(find.byType(TitleBadge), findsNWidgets(2));

    for (final title in ['GM', 'IM']) {
      final badge = find.ancestor(
        of: find.text(title),
        matching: find.byType(TitleBadge),
      );

      expect(tester.getSize(badge).width, greaterThan(10));
    }
  });
}

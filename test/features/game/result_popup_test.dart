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
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/dialogs/dispute_dialog.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/payout_breakdown.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/result_popup.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

final _game = AppLocale.en.buildSync().game;
final _payout = _game.payout;
final _result = _game.result;

Money _usdt(String amount) => Money.parse(amount, isoCode: 'USDT');

/// Captures what the card asked to be exported, without touching the network or
/// the file system.
class _FakeGamesPgn extends GamesPgn {
  List<String>? exported;

  @override
  void build() {}

  @override
  Future<GamesPgnExport> export({
    required List<String> gameIds,
    required String filename,
  }) async {
    exported = gameIds;

    return (
      pgn: '[Event "x"]',
      requested: gameIds.length,
      sent: gameIds.length,
    );
  }
}

GameState _finished({
  required GameStatus status,
  GameSide? winner,
  GameConclusionReason? reason,
  bool isSpectator = false,
  String stake = '10',
  String rake = '0.50',
}) => GameState(
  id: 'g1',
  receivedAt: DateTime.now(),
  ownSide: isSpectator ? null : .white,
  winnerSide: winner,
  conclusionReason: reason,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  status: status,
  isSpectator: isSpectator,
  stakeAmount: stake == '0' ? null : _usdt(stake),
  rakeAmount: _usdt(rake),
  isSettled: true,
  lobbyGame: Game.defaults().copyWith(bet: _usdt(stake)),
);

Future<void> _pump(
  WidgetTester tester,
  GameState gameState, {
  _FakeGamesPgn? pgn,
  bool meIsOfferer = false,
}) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletBalanceProvider.overrideWith(
          (ref) async => const WalletBalance(
            availableUsd: 115.5,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
        if (pgn != null) gamesPgnProvider.overrideWith(() => pgn),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: ResultPopup(
              gameId: 'g1',
              gameState: gameState,
              meIsOfferer: meIsOfferer,
              onDismiss: () {},
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Color? _iconColour(WidgetTester tester, IconData icon) =>
    tester.widget<Icon>(find.byIcon(icon)).color;

/// The headline figure specifically — the payout table below it spells a minus
/// of its own on the rake row, at a much smaller size.
Finder _figureSign(String sign) => find.byWidgetPredicate(
  (widget) =>
      widget is Text && widget.data == sign && widget.style?.fontSize == 44,
);

void main() {
  group('each ending wears its own tone and glyph', () {
    testWidgets('a win is a green trophy over what it credited', (
      tester,
    ) async {
      await _pump(
        tester,
        _finished(status: .finished, winner: .white, reason: .checkmate),
      );

      expect(find.text(_result.youWon), findsOneWidget);
      expect(_iconColour(tester, Icons.emoji_events), Palette.green);
      // The pot less the rake — what actually lands on the balance.
      expect(_figureSign('+'), findsOneWidget);
      expect(find.text('9.50'), findsWidgets);
    });

    testWidgets('the card carries the key the e2e test waits for', (
      tester,
    ) async {
      await _pump(
        tester,
        _finished(status: .resigned, winner: .black, reason: .resignation),
      );

      expect(
        find.descendant(
          of: find.byKey(E2eKeys.gameResult),
          matching: find.text(_result.youLost),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the rematch button carries the key the e2e test taps', (
      tester,
    ) async {
      // The same button offers and accepts, so one key serves both rounds
      // of the e2e: my offer in one, my answer to theirs in the next.
      final lost = _finished(
        status: .resigned,
        winner: .black,
        reason: .resignation,
        stake: '0',
      );

      await _pump(tester, lost);

      expect(find.byKey(E2eKeys.gameRematch), findsOneWidget);

      await _pump(
        tester,
        lost.copyWith(rematchOffered: true, offerNickname: 'qwerty56'),
      );

      expect(find.byKey(E2eKeys.gameRematch), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(E2eKeys.gameRematch),
          matching: find.text(_game.rematch),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a casual card\'s score carries the key the e2e test reads', (
      tester,
    ) async {
      await _pump(
        tester,
        _finished(
          status: .resigned,
          winner: .black,
          reason: .resignation,
          stake: '0',
        ).copyWith(whitePlayerScore: 1, blackPlayerScore: 2),
      );

      // The key is on the figure's own Text, which is what the e2e reads.
      expect(
        tester.widget<Text>(find.byKey(E2eKeys.gameSeriesScore)).data,
        '1 – 2',
      );
    });

    testWidgets('a loss is a red flag over the stake it cost', (tester) async {
      await _pump(
        tester,
        _finished(status: .resigned, winner: .black, reason: .resignation),
      );

      expect(find.text(_result.youLost), findsOneWidget);
      expect(_iconColour(tester, Icons.flag), Palette.red);
      expect(_figureSign('−'), findsOneWidget);
    });

    testWidgets(
      'a draw is gold, not the grey every other ending used to wear',
      (tester) async {
        await _pump(
          tester,
          _finished(
            status: .drawn,
            winner: null,
            reason: .agreement,
            rake: '0',
          ),
        );

        expect(find.text(_game.draw), findsWidgets);
        expect(_iconColour(tester, Icons.check_circle_outline), Palette.yellow);
        expect(_figureSign('±'), findsOneWidget);
      },
    );

    testWidgets('an abort is a gold shield over the word refund', (
      tester,
    ) async {
      await _pump(
        tester,
        _finished(status: .aborted, winner: null, reason: .aborted, rake: '0'),
      );

      expect(_iconColour(tester, Icons.shield_outlined), Palette.yellow);
      // The word, not a number: nothing was won or lost.
      expect(find.text(_result.refund), findsOneWidget);
      expect(find.text(_result.noRatingChange), findsOneWidget);
    });
  });

  group('the way out', () {
    testWidgets('an abort offers the lobby and a new search, not a rematch', (
      tester,
    ) async {
      // A rematch of a game that never started is not a thing to offer.
      await _pump(
        tester,
        _finished(status: .aborted, winner: null, reason: .aborted, rake: '0'),
      );

      expect(find.text(_result.backToLobby), findsOneWidget);
      expect(find.text(_result.findNewGame), findsOneWidget);
      expect(find.text(_game.rematch), findsNothing);
    });

    testWidgets(
      'GR-ROUND-03: a played game offers the analysis and a rematch',
      (tester) async {
        await _pump(tester, _finished(status: .finished, winner: .white));

        expect(find.text(_result.analyze), findsOneWidget);
        expect(find.text(_game.rematch), findsOneWidget);
        expect(find.text(_result.backToLobby), findsNothing);
      },
    );

    testWidgets(
      "GR-INTER-13: a finished board that kept my draw offer's name still offers a rematch",
      (tester) async {
        // I offered a draw; my flag fell first. The row still carries my name
        // as the offerer — of a draw, not of a rematch — and the server accepts
        // my rematch offer over it; so must the card.
        await _pump(
          tester,
          _finished(
            status: .timedOut,
            winner: .black,
          ).copyWith(offerNickname: 'you', rematchOffered: false),
          meIsOfferer: true,
        );

        expect(find.text(_game.rematch), findsOneWidget);
      },
    );

    testWidgets('my own standing rematch offer leaves me only the analysis', (
      tester,
    ) async {
      await _pump(
        tester,
        _finished(
          status: .finished,
          winner: .white,
        ).copyWith(offerNickname: 'you', rematchOffered: true),
        meIsOfferer: true,
      );

      expect(find.text(_result.analyze), findsOneWidget);
      expect(find.text(_game.rematch), findsNothing);
    });

    testWidgets('the share link exports this game and no other', (
      tester,
    ) async {
      final pgn = _FakeGamesPgn();

      await _pump(
        tester,
        _finished(status: .finished, winner: .white),
        pgn: pgn,
      );

      await tester.tap(find.text(_result.sharePgn));
      await tester.pumpAndSettle();

      expect(pgn.exported, ['g1']);
    });
  });

  group('when there is no money to talk about', () {
    testWidgets('a spectator is told nothing about anyone\'s money', (
      tester,
    ) async {
      await _pump(
        tester,
        _finished(status: .finished, winner: .white, isSpectator: true),
      );

      expect(find.byType(PayoutBreakdown), findsNothing);
      expect(find.text(_result.sharePgn), findsNothing);
      // No side of their own, so no figure of their own — the score instead.
      expect(find.textContaining('–'), findsOneWidget);
    });

    testWidgets('a casual game keeps the match score', (tester) async {
      await _pump(
        tester,
        _finished(status: .finished, winner: .white, stake: '0'),
      );

      expect(find.textContaining('–'), findsOneWidget);
      expect(_figureSign('+'), findsNothing);
    });
  });

  testWidgets('an aborted game states the refund instead of going silent', (
    tester,
  ) async {
    // The popup used to gate the whole breakdown on `!isAborted`, so a player
    // whose game was aborted read "game aborted" and nothing about their stake.
    await _pump(tester, _finished(status: .aborted, winner: null, rake: '0'));

    expect(find.text(_game.gameAborted), findsWidgets);
    expect(find.byType(PayoutBreakdown), findsOneWidget);
    expect(find.text(_payout.refunded), findsOneWidget);
  });

  testWidgets('an aborted game shows no score, because none was played', (
    tester,
  ) async {
    await _pump(tester, _finished(status: .aborted, winner: null, rake: '0'));

    expect(find.textContaining('–'), findsNothing);
  });

  testWidgets('a decided game shows what was credited', (tester) async {
    await _pump(tester, _finished(status: .finished, winner: .white));

    expect(find.text(_payout.creditedToBalance), findsOneWidget);
  });

  group('a forfeit is the one ending worth disputing', () {
    testWidgets('the losing side is offered the server\'s record', (
      tester,
    ) async {
      await _pump(
        tester,
        _finished(status: .forfeited, winner: .black, reason: .disconnect),
      );

      expect(find.text(_game.dispute.link), findsOneWidget);

      await tester.tap(find.text(_game.dispute.link));
      await tester.pumpAndSettle();

      expect(find.byType(DisputeDialog), findsOneWidget);
    });

    testWidgets('winning by one is not a grievance', (tester) async {
      await _pump(
        tester,
        _finished(status: .forfeited, winner: .white, reason: .disconnect),
      );

      expect(find.text(_game.dispute.link), findsNothing);
    });

    testWidgets('an ordinary loss has nothing to dispute', (tester) async {
      await _pump(
        tester,
        _finished(status: .resigned, winner: .black, reason: .resignation),
      );

      expect(find.text(_game.dispute.link), findsNothing);
    });
  });
}

// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/create_game/integration/draft.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/dialogs/dispute_dialog.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/payout_breakdown.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/result_celebration.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/result_popup.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/responsible/integration/providers.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

final _game = AppLocale.en.buildSync().game;
final _addFunds = AppLocale.en.buildSync().lobby.balanceCard.addFunds;
final _decline = AppLocale.en.buildSync().common.decline;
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

/// [available] is the balance the wallet answers with; null leaves it loading,
/// the way it is while a settlement is being re-read. [isRealMoneyAllowed] is
/// the region a new-game draft is seeded for.
///
/// The card sits on its game's own address, with the home page at `/` — where
/// "Find a new game" leads — and the search page at `/play` beside it.
Future<void> _pump(
  WidgetTester tester,
  GameState gameState, {
  _FakeGamesPgn? pgn,
  bool meIsOfferer = false,
  double? available = 115.5,
  bool isPaused = false,
  bool isRealMoneyAllowed = true,
  VoidCallback? onBalanceRead,
}) async {
  var balanceReads = 0;

  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final router = GoRouter(
    initialLocation: '/g1',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/g1',
        builder: (_, _) => Scaffold(
          body: ResultPopup(
            gameId: 'g1',
            gameState: gameState,
            meIsOfferer: meIsOfferer,
            onDismiss: () {},
          ),
        ),
      ),
      GoRoute(
        path: '/play',
        builder: (_, _) => const Scaffold(body: Text('matchmaking')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletBalanceProvider.overrideWith((ref) {
          onBalanceRead?.call();

          // Answered once; a re-read (the settlement's refresh) stays pending.
          if (available == null || balanceReads++ > 0) {
            return Completer<WalletBalance>().future;
          }

          return Future.value(
            WalletBalance(
              availableUsd: available,
              pendingUsd: 0,
              currency: 'USD',
            ),
          );
        }),
        isMoneyPlayBlockedProvider.overrideWithValue(isPaused),
        isRealMoneyAllowedProvider.overrideWithValue(isRealMoneyAllowed),
        if (pgn != null) gamesPgnProvider.overrideWith(() => pgn),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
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

    testWidgets('a player reads their own wins first, whichever colour they had', (
      tester,
    ) async {
      // Every rematch swaps the colours (EG-501). With "white – black" a player
      // in black would read the opponent's number first: 2 – 1 to them read as
      // a lead when they were behind.
      await _pump(
        tester,
        _finished(
          status: .resigned,
          winner: .white,
          reason: .resignation,
          stake: '0',
        ).copyWith(ownSide: .black, whitePlayerScore: 2, blackPlayerScore: 1),
      );

      expect(
        tester.widget<Text>(find.byKey(E2eKeys.gameSeriesScore)).data,
        '1 – 2',
      );
    });

    testWidgets('a spectator reads the score white first', (tester) async {
      await _pump(
        tester,
        _finished(
          status: .resigned,
          winner: .white,
          reason: .resignation,
          stake: '0',
          isSpectator: true,
        ).copyWith(whitePlayerScore: 2, blackPlayerScore: 1),
      );

      expect(
        tester.widget<Text>(find.byKey(E2eKeys.gameSeriesScore)).data,
        '2 – 1',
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
    testWidgets(
      'an abort offers a new search, not a rematch nor "Back to lobby"',
      (tester) async {
        // A rematch of a game that never started is not a thing to offer, and
        // the way back to the lobby is the browser's and the app bar's (EG-759).
        await _pump(
          tester,
          _finished(
            status: .aborted,
            winner: null,
            reason: .aborted,
            rake: '0',
          ),
        );

        expect(find.text('Back to lobby'), findsNothing);
        expect(find.text(_result.findNewGame), findsOneWidget);
        expect(find.byKey(E2eKeys.gameRematch), findsNothing);
      },
    );

    testWidgets(
      "a new game after an abort goes home with the game's own terms on the form, its recording choice kept",
      (tester) async {
        // The home form is where the next game is chosen — its Find an
        // opponent, a lobby row or a game of the player's own — so the button
        // lands there rather than in a search the player never asked for
        // (EG-764).
        // A free draft takes over a staked Off game's terms. Edited in as a
        // stake set from zero they would turn Full; handed over whole, the
        // search is Off as the game was.
        final aborted = _finished(
          status: .aborted,
          winner: null,
          reason: .aborted,
          rake: '0',
        );

        await _pump(
          tester,
          aborted.copyWith(
            lobbyGame: aborted.lobbyGame!.copyWith(recordable: false),
          ),
          isRealMoneyAllowed: false,
        );

        final container = ProviderScope.containerOf(
          tester.element(find.byType(ResultPopup)),
        );

        expect(container.read(newGameDraftProvider).bet.isZero, isTrue);

        await tester.tap(find.text(_result.findNewGame));
        await tester.pumpAndSettle();

        final draft = container.read(newGameDraftProvider);

        expect(find.text('home'), findsOneWidget);
        expect(find.text('matchmaking'), findsNothing);
        expect(draft.bet, _usdt('10'));
        expect(draft.recordable, isFalse);
      },
    );

    testWidgets(
      'GR-ROUND-03: a played game offers the analysis and a rematch',
      (tester) async {
        await _pump(tester, _finished(status: .finished, winner: .white));

        expect(find.text(_result.analyze), findsOneWidget);
        expect(find.byKey(E2eKeys.gameRematch), findsOneWidget);
        expect(find.text('Back to lobby'), findsNothing);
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

        expect(find.byKey(E2eKeys.gameRematch), findsOneWidget);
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
      expect(find.byKey(E2eKeys.gameRematch), findsNothing);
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

  group('a staked rematch puts the stake up again', () {
    final shortBy6 = _game.rematchStake.needMore(
      amount: formatMoneyNoTrailingZeroes(_usdt('6')),
    );

    GameState lost() => _finished(status: .resigned, winner: .black);

    testWidgets(
      'GR-SCORE-08: a staked rematch the player cannot cover says what is missing',
      (tester) async {
        await _pump(tester, lost(), available: 4);

        expect(find.text(shortBy6), findsOneWidget);
        expect(find.text(_addFunds), findsOneWidget);
        expect(find.byKey(E2eKeys.gameRematch), findsNothing);
      },
    );

    testWidgets("the opponent's offer can still be declined", (tester) async {
      await _pump(
        tester,
        lost().copyWith(rematchOffered: true, offerNickname: 'qwerty56'),
        available: 4,
      );

      expect(find.text(shortBy6), findsOneWidget);
      expect(find.text(_decline), findsOneWidget);
      expect(find.byKey(E2eKeys.gameRematch), findsNothing);
    });

    testWidgets('my own offer the balance no longer covers says so', (
      tester,
    ) async {
      // The other player's accept will be refused; better said now.
      await _pump(
        tester,
        lost().copyWith(rematchOffered: true, offerNickname: 'you'),
        meIsOfferer: true,
        available: 4,
      );

      expect(find.text(shortBy6), findsOneWidget);
      expect(find.text(_result.analyze), findsOneWidget);
    });

    testWidgets('the rematch button says what it puts up again', (
      tester,
    ) async {
      await _pump(tester, lost());

      expect(
        find.descendant(
          of: find.byKey(E2eKeys.gameRematch),
          matching: find.text('Rematch · \$10'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a stake with cents keeps them on the button', (tester) async {
      await _pump(
        tester,
        _finished(status: .finished, winner: .white, stake: '2.50'),
      );

      expect(find.text('Rematch · \$2.50'), findsOneWidget);
    });

    testWidgets('a free rematch names no stake', (tester) async {
      await _pump(
        tester,
        _finished(status: .resigned, winner: .black, stake: '0'),
      );

      expect(
        find.descendant(
          of: find.byKey(E2eKeys.gameRematch),
          matching: find.text(_game.rematch),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a balance that covers the stake offers the rematch', (
      tester,
    ) async {
      await _pump(tester, lost(), available: 10);

      expect(find.byKey(E2eKeys.gameRematch), findsOneWidget);
      expect(find.text(shortBy6), findsNothing);
    });

    testWidgets('a balance not known yet leaves the decision to the server', (
      tester,
    ) async {
      // Right after a settlement the balance is being read again; a winner
      // must not be told they are short of what they have just won.
      await _pump(tester, lost(), available: null);

      expect(find.byKey(E2eKeys.gameRematch), findsOneWidget);
    });

    testWidgets('a balance being read again still leaves it to the server', (
      tester,
    ) async {
      // The settlement invalidates the balance, and until the new one arrives
      // the value in hand is the one from before the payout.
      await _pump(tester, lost(), available: 4);

      ProviderScope.containerOf(
        tester.element(find.byType(ResultPopup)),
      ).invalidate(walletBalanceProvider);
      // A frame's worth of time: the provider rebuilds on the scheduler's tick,
      // which a zero-length pump does not reach.
      await tester.pump(const Duration(milliseconds: 16));

      expect(find.byKey(E2eKeys.gameRematch), findsOneWidget);
      expect(find.text(shortBy6), findsNothing);
    });

    testWidgets('a money-play pause holds the rematch and says why', (
      tester,
    ) async {
      await _pump(tester, lost(), isPaused: true);

      expect(find.text(_game.rematchStake.paused), findsOneWidget);
      expect(find.byKey(E2eKeys.gameRematch), findsNothing);
      expect(find.text(_addFunds), findsNothing);
    });

    testWidgets('a spectator is not told what anybody is short of', (
      tester,
    ) async {
      var reads = 0;

      await _pump(
        tester,
        _finished(status: .resigned, winner: .black, isSpectator: true),
        available: 4,
        onBalanceRead: () => reads++,
      );

      expect(find.text(shortBy6), findsNothing);
      // Nor is their own wallet asked about a stake they are not putting up.
      expect(reads, 0);
    });
  });

  testWidgets('GR-ROUND-09: an arena board offers no rematch', (tester) async {
    // One pairing of a tournament: the arena pairs both players again, and
    // the server refuses a rematch there.
    final arena = _finished(status: .finished, winner: .white);

    await _pump(
      tester,
      arena.copyWith(lobbyGame: arena.lobbyGame!.copyWith(type: .tournament)),
    );

    expect(find.byKey(E2eKeys.gameRematch), findsNothing);
    expect(find.text(_result.analyze), findsOneWidget);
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

    testWidgets(
      'an arena pairing lost for a first move never made is a plain loss, still open to dispute',
      (tester) async {
        // Not a lost connection: no "connection timed out", no grace window
        // note, no bolt — the ending line says what happened.
        await _pump(
          tester,
          _finished(
            status: .forfeited,
            winner: .black,
            reason: .noFirstMove,
            stake: '0',
          ).copyWith(disconnectGrace: const Duration(seconds: 60)),
        );

        expect(find.text(_result.youLost), findsOneWidget);
        expect(find.text(_result.forfeitTitle), findsNothing);
        expect(find.text(_result.forfeitSubtitle(grace: '1:00')), findsNothing);
        expect(find.byIcon(Icons.bolt), findsNothing);
        expect(find.text(_game.ending.youMissedFirstMove), findsOneWidget);
        expect(find.text(_game.dispute.link), findsOneWidget);
      },
    );

    testWidgets(
      'a game lost to a lapsed capture says so, not a lost connection',
      (tester) async {
        // The grace window decides a disconnect, not a lapse: a lapse is the
        // recording's own 30 seconds, whatever the connection's window is.
        await _pump(
          tester,
          _finished(
            status: .forfeited,
            winner: .black,
            reason: .captureLost,
          ).copyWith(disconnectGrace: const Duration(seconds: 60)),
        );

        expect(find.text(_result.captureLostTitle), findsOneWidget);
        expect(find.text(_result.captureLostSubtitle), findsOneWidget);
        expect(find.text(_result.forfeitTitle), findsNothing);
        expect(find.text(_result.forfeitSubtitle(grace: '1:00')), findsNothing);
        expect(find.byIcon(Icons.bolt), findsNothing);
        expect(_iconColour(tester, Icons.videocam_off_outlined), Palette.red);
        // Still a forfeit the loser may question.
        expect(find.text(_game.dispute.link), findsOneWidget);
      },
    );

    testWidgets("a win on the opponent's lapsed capture says why", (
      tester,
    ) async {
      await _pump(
        tester,
        _finished(
          status: .forfeited,
          winner: .white,
          reason: .captureLost,
        ).copyWith(disconnectGrace: const Duration(seconds: 60)),
      );

      expect(find.text(_result.captureWonTitle), findsOneWidget);
      expect(
        find.text(_result.opponentCaptureLostSubtitle(opponent: 'qwerty56')),
        findsOneWidget,
      );
      expect(find.text(_result.abandonmentTitle), findsNothing);
      expect(
        find.text(
          _result.opponentForfeitSubtitle(opponent: 'qwerty56', grace: '1:00'),
        ),
        findsNothing,
      );
    });

    testWidgets('an ordinary loss has nothing to dispute', (tester) async {
      await _pump(
        tester,
        _finished(status: .resigned, winner: .black, reason: .resignation),
      );

      expect(find.text(_game.dispute.link), findsNothing);
    });
  });

  // EG-733: a win and a loss wore the same still card. The win is marked, the
  // loss is left quiet — nobody wants a show put on over a game they lost.
  testWidgets('a win is celebrated on the card, once', (tester) async {
    await _pump(tester, _finished(status: .finished, winner: .white));

    expect(find.byType(WinBurst), findsOneWidget);
    // `_pump` settled: the burst plays out and ends, it does not loop.
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a loss, a draw and a watched game get no celebration', (
    tester,
  ) async {
    await _pump(tester, _finished(status: .finished, winner: .black));

    expect(find.byType(WinBurst), findsNothing);

    await _pump(tester, _finished(status: .drawn));

    expect(find.byType(WinBurst), findsNothing);

    await _pump(
      tester,
      _finished(status: .finished, winner: .white, isSpectator: true),
    );

    expect(find.byType(WinBurst), findsNothing);
  });
}

// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_ending_text.dart';

final _ending = AppLocale.en.buildSync().game.ending;
final _game = AppLocale.en.buildSync().game;

/// Where white's flag fell: black has a lone king, white is on move.
const _whiteOnMove = '6k1/R7/Q3P3/8/8/8/PPP2PP1/RN2KBN1 w Q - 1 17';

/// Where black's flag fell: white has a lone king, black is on move.
const _blackOnMove = 'r7/4k3/8/8/8/4K3/8/8 b - - 1 18';

GameState _state({
  required GameStatus status,
  GameConclusionReason? reason,
  GameSide? winner,
  GameSide? ownSide = GameSide.white,
  String? concludedBy,
  bool isCheckmate = false,
  bool isStalemate = false,
  String? fen,
}) => GameState(
  id: 'g1',
  receivedAt: DateTime.now(),
  status: status,
  winnerSide: winner,
  conclusionReason: reason,
  concludedBy: concludedBy,
  ownSide: ownSide,
  isSpectator: ownSide == null,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  checkmate: isCheckmate,
  stalemate: isStalemate,
  fen: fen,
);

Future<String> _label(WidgetTester tester, GameState gameState) async {
  late String label;

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Builder(
          builder: (context) {
            label = gameEndingLabel(context, gameState);

            return const SizedBox.shrink();
          },
        ),
      ),
    ),
  );

  return label;
}

void main() {
  group('the reason the server recorded', () {
    testWidgets('a resignation is written from the loser\'s point of view', (
      tester,
    ) async {
      // White is us and white lost, so we are the one who resigned.
      expect(
        await _label(
          tester,
          _state(status: .resigned, reason: .resignation, winner: .black),
        ),
        _ending.youResigned,
      );
    });

    testWidgets('the opponent resigning names them', (tester) async {
      expect(
        await _label(
          tester,
          _state(status: .resigned, reason: .resignation, winner: .white),
        ),
        _ending.opponentResigned(nickname: 'qwerty56'),
      );
    });

    testWidgets('a spectator hears both sides as the opponent', (tester) async {
      expect(
        await _label(
          tester,
          _state(
            status: .resigned,
            reason: .resignation,
            winner: .white,
            ownSide: null,
          ),
        ),
        _ending.opponentResigned(nickname: 'qwerty56'),
      );
    });

    testWidgets('an agreed draw says so, and a stalemate does not', (
      tester,
    ) async {
      // The distinction the status alone could never make.
      expect(
        await _label(tester, _state(status: .drawn, reason: .agreement)),
        _ending.drawByAgreement,
      );
      expect(
        await _label(tester, _state(status: .drawn, reason: .stalemate)),
        _ending.drawByStalemate,
      );
    });

    testWidgets('the two rule draws are told apart', (tester) async {
      expect(
        await _label(tester, _state(status: .drawn, reason: .fiftyMove)),
        _ending.drawByFiftyMove,
      );
      expect(
        await _label(
          tester,
          _state(status: .drawn, reason: .insufficientMaterial),
        ),
        _ending.drawByInsufficientMaterial,
      );
    });

    testWidgets(
      'GR-CLOCK-13: a flag against a side that cannot mate reads as a draw, and says whose flag fell',
      (tester) async {
        // The side whose flag fell is the side to move on the board the round
        // ended on: a move after the flag is never played.
        expect(
          await _label(
            tester,
            _state(
              status: .drawn,
              reason: .timeoutInsufficientMaterial,
              fen: _whiteOnMove,
            ),
          ),
          _ending.youTimedOutNoMate(nickname: 'qwerty56'),
        );
        expect(
          await _label(
            tester,
            _state(
              status: .drawn,
              reason: .timeoutInsufficientMaterial,
              fen: _blackOnMove,
            ),
          ),
          _ending.opponentTimedOutNoMate(nickname: 'qwerty56'),
        );
        // A spectator hears the flagged player named — white, here 'you'.
        expect(
          await _label(
            tester,
            _state(
              status: .drawn,
              reason: .timeoutInsufficientMaterial,
              fen: _whiteOnMove,
              ownSide: null,
            ),
          ),
          _ending.opponentTimedOutNoMate(nickname: 'you'),
        );
        // No position to read it off: nobody is named.
        expect(
          await _label(
            tester,
            _state(status: .drawn, reason: .timeoutInsufficientMaterial),
          ),
          _ending.drawByTimeoutNoMate,
        );
      },
    );

    testWidgets('GR-CLOCK-07: a first move never made says whose it was', (
      tester,
    ) async {
      // A voided round has no loser; the server names the player who did
      // not move.
      expect(
        await _label(
          tester,
          _state(status: .aborted, reason: .noFirstMove, concludedBy: 'you'),
        ),
        _ending.youMissedFirstMove,
      );
      expect(
        await _label(
          tester,
          _state(
            status: .aborted,
            reason: .noFirstMove,
            concludedBy: 'qwerty56',
          ),
        ),
        _ending.opponentMissedFirstMove(nickname: 'qwerty56'),
      );
      // On an arena board the pairing is lost, and the winner says whose.
      expect(
        await _label(
          tester,
          _state(status: .forfeited, reason: .noFirstMove, winner: .black),
        ),
        _ending.youMissedFirstMove,
      );
    });

    testWidgets(
      'GR-PRES-11: a round voided by a player gone says whose it was',
      (tester) async {
        // Gone before both sides had moved: a void, not a loss, so no winner
        // to read the player from — the name the server sends is the one.
        expect(
          await _label(
            tester,
            _state(
              status: .aborted,
              reason: .disconnect,
              concludedBy: 'qwerty56',
            ),
          ),
          _ending.opponentDisconnected(nickname: 'qwerty56'),
        );
        expect(
          await _label(
            tester,
            _state(status: .aborted, reason: .disconnect, concludedBy: 'you'),
          ),
          _ending.youDisconnected,
        );
      },
    );

    testWidgets('a round voided by our own outage blames nobody', (
      tester,
    ) async {
      // The server names nobody when the platform was down while the window
      // ran: the line falls back to the plain abort, never a blank name.
      expect(
        await _label(tester, _state(status: .aborted, reason: .noFirstMove)),
        _ending.aborted,
      );
      expect(
        await _label(tester, _state(status: .aborted, reason: .disconnect)),
        _ending.aborted,
      );
    });

    testWidgets('a lapsed capture says whose it was', (tester) async {
      // Black won, so white's recording is the one that stopped.
      expect(
        await _label(
          tester,
          _state(status: .forfeited, reason: .captureLost, winner: .black),
        ),
        _ending.youLostCapture,
      );
      expect(
        await _label(
          tester,
          _state(
            status: .forfeited,
            reason: .captureLost,
            winner: .black,
            ownSide: .black,
          ),
        ),
        _ending.opponentLostCapture(nickname: 'you'),
      );
      // A spectator hears the player whose recording stopped named.
      expect(
        await _label(
          tester,
          _state(
            status: .forfeited,
            reason: .captureLost,
            winner: .black,
            ownSide: null,
          ),
        ),
        _ending.opponentLostCapture(nickname: 'you'),
      );
    });

    testWidgets('a round voided by a lapsed capture names the player', (
      tester,
    ) async {
      // Before both sides moved a lapse voids the round: no winner to read
      // the player from, so the name the server sends is the one.
      expect(
        await _label(
          tester,
          _state(
            status: .aborted,
            reason: .captureLost,
            concludedBy: 'qwerty56',
          ),
        ),
        _ending.opponentLostCapture(nickname: 'qwerty56'),
      );
    });

    testWidgets('both recordings stopped voids and blames nobody', (
      tester,
    ) async {
      // Both seats down at once is presumed the platform's fault: the server
      // names nobody, and neither does the line.
      expect(
        await _label(tester, _state(status: .aborted, reason: .captureLost)),
        _ending.bothLostCapture,
      );
    });

    testWidgets(
      'GR-PRES-04: checkmate, timeout, disconnect and abort each say what they are',
      (tester) async {
        expect(
          await _label(
            tester,
            _state(status: .finished, reason: .checkmate, winner: .white),
          ),
          _ending.checkmate,
        );
        expect(
          await _label(
            tester,
            _state(status: .timedOut, reason: .timeout, winner: .black),
          ),
          _ending.youTimedOut,
        );
        expect(
          await _label(
            tester,
            _state(status: .forfeited, reason: .disconnect, winner: .black),
          ),
          _ending.youDisconnected,
        );
        expect(
          await _label(tester, _state(status: .aborted, reason: .aborted)),
          _ending.aborted,
        );
      },
    );
  });

  group('a game that ended before the server named endings', () {
    testWidgets(
      'a draw with a reason this build does not know reads as a plain draw',
      (tester) async {
        // What a build older than the reason shows for it: the frame reads
        // the unknown reason as none, and the status says the rest.
        expect(await _label(tester, _state(status: .drawn)), _game.draw);
      },
    );

    testWidgets('falls back to reading the status', (tester) async {
      expect(
        await _label(tester, _state(status: .resigned, winner: .white)),
        contains(_game.sideResigned(context: SideContext.black)),
      );
      expect(await _label(tester, _state(status: .aborted)), _game.gameAborted);
    });

    testWidgets(
      'a terminal frame with no winner says nothing rather than throwing',
      (tester) async {
        // Four arms used to reach for winnerSide! and crash on exactly this.
        for (final status in [
          GameStatus.resigned,
          GameStatus.timedOut,
          GameStatus.forfeited,
        ]) {
          expect(await _label(tester, _state(status: status)), '');
        }

        expect(
          await _label(tester, _state(status: .finished, isCheckmate: true)),
          '',
        );
      },
    );
  });
}

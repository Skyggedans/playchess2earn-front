import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// Localized description of how the game ended, written from the player's side
/// of the board ("You resigned", not "White resigned").
///
/// Prefers the reason the server recorded. Falls back to reading the status for
/// games — and rounds, which carry their own reason since the rounds endpoint
/// exposed it — that ended before the server stamped one.
String gameEndingLabel(BuildContext context, GameState gameState) {
  final l10n = context.t.game.ending;
  final reason = gameState.conclusionReason;

  if (reason == null) return _fromStatus(context, gameState);

  // Whose ending it was: the loser's, or on a voided round the player whose
  // absence voided it — a void has no loser, and the server names them. A
  // spectator has no side, so both of them read as the opponent's — which is
  // how a spectator should hear it.
  final whose =
      gameState.winnerSide?.opposite ??
      _sideNamed(gameState, gameState.concludedBy);

  final isMine = whose != null && whose == gameState.ownSide;
  final other = _nicknameOf(gameState, whose);

  return switch (reason) {
    .checkmate => l10n.checkmate,
    .resignation =>
      isMine ? l10n.youResigned : l10n.opponentResigned(nickname: other),
    .timeout =>
      isMine ? l10n.youTimedOut : l10n.opponentTimedOut(nickname: other),
    // A round voided by our own outage names nobody.
    .disconnect || .noFirstMove when whose == null => l10n.aborted,
    .disconnect =>
      isMine
          ? l10n.youDisconnected
          : l10n.opponentDisconnected(nickname: other),
    // Both seats down at once is presumed the platform's fault: a void that
    // names nobody (GR-PRES-17).
    .captureLost when whose == null => l10n.bothLostCapture,
    .captureLost =>
      isMine ? l10n.youLostCapture : l10n.opponentLostCapture(nickname: other),
    .agreement => l10n.drawByAgreement,
    .stalemate => l10n.drawByStalemate,
    .fiftyMove => l10n.drawByFiftyMove,
    .insufficientMaterial => l10n.drawByInsufficientMaterial,
    .aborted => l10n.aborted,
    .noFirstMove =>
      isMine
          ? l10n.youMissedFirstMove
          : l10n.opponentMissedFirstMove(nickname: other),
    // Drawn, but the flag fell: whose it was is the side to move on the board
    // the round ended on, as a move after the flag is never played.
    .timeoutInsufficientMaterial => switch (_sideToMove(gameState.fen)) {
      null => l10n.drawByTimeoutNoMate,
      final flagged when flagged == gameState.ownSide => l10n.youTimedOutNoMate(
        nickname: _nicknameOf(gameState, flagged.opposite),
      ),
      final flagged => l10n.opponentTimedOutNoMate(
        nickname: _nicknameOf(gameState, flagged),
      ),
    },
  };
}

/// The side to move in [fen], its second field; null without a position.
GameSide? _sideToMove(String? fen) =>
    switch (fen?.split(' ').elementAtOrNull(1)) {
      'w' => .white,
      'b' => .black,
      _ => null,
    };

GameSide? _sideNamed(GameState gameState, String? nickname) =>
    switch (nickname) {
      null => null,
      _ when nickname == gameState.whitePlayerNickname => .white,
      _ when nickname == gameState.blackPlayerNickname => .black,
      _ => null,
    };

String _nicknameOf(GameState gameState, GameSide? side) =>
    (side == .white
        ? gameState.whitePlayerNickname
        : gameState.blackPlayerNickname) ??
    '';

/// What the ending looked like before the server named it.
///
/// Every arm that needs a winner guards on one first: a frame that ends a game
/// without naming a side used to throw here, four times over.
String _fromStatus(BuildContext context, GameState gameState) {
  final l10n = context.t.game;
  final winner = gameState.winnerSide;

  String victorious(GameSide side) =>
      l10n.sideIsVictorious(context: SideContext.values.byName(side.name));

  return switch (gameState.status) {
    .aborted => l10n.gameAborted,
    .drawn when gameState.stalemate => '${l10n.stalemate} • ${l10n.draw}',
    .drawn => l10n.draw,
    .finished when gameState.checkmate && winner != null =>
      '${l10n.checkmate} • ${victorious(winner)}',
    .finished when gameState.stalemate => l10n.stalemate,
    .resigned when winner != null =>
      '${l10n.sideResigned(context: SideContext.values.byName(winner.opposite.name))} • ${victorious(winner)}',
    .timedOut when winner != null =>
      '${l10n.sideTimedOut(context: SideContext.values.byName(winner.opposite.name))} • ${victorious(winner)}',
    .forfeited when winner != null =>
      '${l10n.sideForfeited(context: SideContext.values.byName(winner.opposite.name))} • ${victorious(winner)}',
    _ => '',
  };
}

class GameEndingText extends StatelessWidget {
  const GameEndingText({super.key, required this._gameState, this._style});

  final GameState _gameState;
  final TextStyle? _style;

  @override
  Widget build(BuildContext context) {
    return Text(gameEndingLabel(context, _gameState), style: _style);
  }
}

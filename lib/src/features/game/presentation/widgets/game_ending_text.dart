import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// Localized description of how the game ended, written from the player's side
/// of the board ("You resigned", not "White resigned").
///
/// Prefers the reason the server recorded. Falls back to reading the status for
/// games that ended before it did so, and for the analysis panel, which projects
/// a past round onto a copy of the state and cannot know the reason of a round
/// it is only replaying.
String gameEndingLabel(BuildContext context, GameState gameState) {
  final l10n = context.t.game.ending;
  final reason = gameState.conclusionReason;

  if (reason == null) return _fromStatus(context, gameState);

  // Whose ending it was. A spectator has no side, so both of them read as the
  // opponent's — which is how a spectator should hear it.
  final loser = gameState.winnerSide?.opposite;
  final isMine = loser != null && loser == gameState.ownSide;
  final other = _nicknameOf(gameState, loser);

  return switch (reason) {
    .checkmate => l10n.checkmate,
    .resignation =>
      isMine ? l10n.youResigned : l10n.opponentResigned(nickname: other),
    .timeout =>
      isMine ? l10n.youTimedOut : l10n.opponentTimedOut(nickname: other),
    .disconnect =>
      isMine
          ? l10n.youDisconnected
          : l10n.opponentDisconnected(nickname: other),
    .agreement => l10n.drawByAgreement,
    .stalemate => l10n.drawByStalemate,
    .fiftyMove => l10n.drawByFiftyMove,
    .insufficientMaterial => l10n.drawByInsufficientMaterial,
    .aborted => l10n.aborted,
  };
}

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

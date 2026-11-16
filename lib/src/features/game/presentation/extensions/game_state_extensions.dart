import 'package:playchess2earn/src/features/game/application/chess/material_advantage.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

extension GameStateSeriesScore on GameState {
  /// The series score as the board shows it, `2 – 1`. A score no frame has
  /// carried yet reads as nil–nil rather than as nothing.
  String get seriesScore =>
      '${whitePlayerScore ?? 0} – ${blackPlayerScore ?? 0}';

  /// The series score as a player reads it: their own wins first, whichever
  /// colour they have now — every rematch swaps the colours (EG-501), and a
  /// "white – black" figure with no names beside it would put the opponent's
  /// number first for whoever sits black. A spectator, who has no side, reads
  /// it as the board shows it.
  String get ownSeriesScore {
    final white = whitePlayerScore ?? 0;
    final black = blackPlayerScore ?? 0;

    if (ownSide == .black) return '$black – $white';

    return '$white – $black';
  }
}

extension GameStateForRound on GameState {
  /// This state as [round] left it: its status, winner, ending and final
  /// position in place of the current round's (whose flag fell on a drawn
  /// flag is read off that position), and the seats it was played in — every
  /// rematch swaps the colours (EG-501), so the viewer may have sat the other
  /// way round.
  /// Null when the round list has not loaded — the game itself is then the
  /// best there is. A round that recorded no ending gets none, so its label
  /// comes from its status rather than from a reason that belongs to a later
  /// round; a round from a server that names no seats keeps the game's.
  GameState forRound(GameRound? round) {
    if (round == null) return this;

    final white = round.whitePlayerNickname ?? whitePlayerNickname;
    final black = round.blackPlayerNickname ?? blackPlayerNickname;

    final me = switch (ownSide) {
      .white => whitePlayerNickname,
      .black => blackPlayerNickname,
      null => null,
    };

    // The plates beside the board read their player off the lobby game by
    // side, so those swap with the nicknames: otherwise a strip showing the
    // round's white carries the player who is white in the live round (EG-569).
    final isSwapped = white != whitePlayerNickname;
    final game = lobbyGame;
    final played = game == null || !isSwapped
        ? game
        : game.copyWith(
            whitePlayer: game.blackPlayer,
            blackPlayer: game.whitePlayer,
          );

    return copyWith(
      // The match's rating change belongs to a player, not a colour: it goes
      // where they sat in this round (EG-749).
      whiteRatingDelta: isSwapped ? blackRatingDelta : whiteRatingDelta,
      blackRatingDelta: isSwapped ? whiteRatingDelta : blackRatingDelta,
      status: round.status,
      winnerSide: round.winnerSide,
      conclusionReason: round.conclusionReason,
      concludedBy: round.concludedBy,
      fen: round.fen,
      lobbyGame: played,
      whitePlayerNickname: white,
      blackPlayerNickname: black,
      ownSide: me == null
          ? ownSide
          : me == white
          ? .white
          : me == black
          ? .black
          : ownSide,
    );
  }
}

extension GameStateMaterial on GameState {
  /// Who is ahead on material in the current position, by how much; null
  /// when level, before a position has arrived, and in the variants where the
  /// count means nothing (see [materialAdvantage]).
  MaterialAdvantage? get materialAdvantage {
    final fen = this.fen;
    final variant = lobbyGame?.variant;

    if (fen == null || variant == null) return null;

    return materialAdvantageOf(fen: fen, variant: variant);
  }
}

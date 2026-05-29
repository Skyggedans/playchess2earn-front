import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/entities/position_evaluation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';

part 'game_state.freezed.dart';

@Freezed(fromJson: false, toJson: false)
abstract class GameState with _$GameState {
  const factory GameState({
    required DateTime receivedAt,
    String? id,
    String? blackPlayerNickname,
    String? offerNickname,
    String? whitePlayerNickname,
    GameSide? currentSide,
    GameTimeLimit? gameTime,
    Move? lastMove,
    Game? lobbyGame,
    GameStatus? status,
    GameSide? winnerSide,
    @Default(Duration.zero) Duration whitePlayerTime,
    @Default(Duration.zero) Duration blackPlayerTime,
    @Default(Duration.zero) Duration time,
    @Default(Duration.zero) Duration timeIncrement,
    @Default([]) List<Move> moves,
    @Default(0) int viewers,
    @Default(0) int bets,
    @Default(0) int halfMoves,
    @Default(1) int fullMoves,
    @Default(0) int whitePlayerScore,
    @Default(0) int blackPlayerScore,
    @Default(0) int currentRoundNumber,
    @Default(false) bool rematchOffered,
    PositionEvaluation? evaluation,
    // Calculated fields
    DateTime? timersUpdatedAt,
    @Default(IListConst([])) IList<Move> history,
    @Default(IMapConst({})) IMap<String, ISet<String>> legalMoves,
    @Default(IMapConst({})) IMap<Piece, int> capturedPieces,
    @Default(false) bool inCheck,
    @Default(false) bool checkmate,
    @Default(false) bool stalemate,
    @Default(true) bool isSpectator,
    String? fen,
    GameSide? ownSide,
  }) = _GameState;
}

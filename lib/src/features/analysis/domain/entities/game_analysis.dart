import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_analysis.freezed.dart';

/// Lifecycle of a post-game analysis: the deeper engine pass runs server-side,
/// so the client polls while it's [pending].
enum GameAnalysisStatus { pending, ready, failed }

/// The engine's verdict on a move, mildest to worst. Absent means the move was
/// sound (matched or nearly matched the engine's choice).
enum MoveQuality { inaccuracy, mistake, blunder }

/// Which side played a move. Kept feature-local so analysis stays independent of
/// the game feature's domain.
enum MoveSide { white, black }

@Freezed(fromJson: false, toJson: false)
abstract class GameAnalysis with _$GameAnalysis {
  const factory GameAnalysis({
    required GameAnalysisStatus status,
    String? engine,
    int? depth,
    int? moveTimeMs,
    @Default([]) List<MoveAnalysis> moves,
    PlayerAccuracy? white,
    PlayerAccuracy? black,
  }) = _GameAnalysis;
}

@Freezed(fromJson: false, toJson: false)
abstract class MoveAnalysis with _$MoveAnalysis {
  const factory MoveAnalysis({
    required int ply,
    required MoveSide side,
    String? san,
    String? uci,
    int? cp,
    int? mate,
    String? bestMove,

    /// The engine's best line in the position before this ply, UCI, starting
    /// with [bestMove] — null when the server sent none.
    List<String>? pv,
    @Default(0) int cpLoss,
    MoveQuality? quality,

    /// FEN of the position after this ply — lets the analysis board render any
    /// round without replaying moves.
    String? fen,
  }) = _MoveAnalysis;
}

@Freezed(fromJson: false, toJson: false)
abstract class PlayerAccuracy with _$PlayerAccuracy {
  const factory PlayerAccuracy({
    @Default(100) double accuracy,
    @Default(0) int acpl,
    @Default(0) int inaccuracies,
    @Default(0) int mistakes,
    @Default(0) int blunders,
  }) = _PlayerAccuracy;
}

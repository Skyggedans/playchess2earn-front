import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/entities/position_evaluation.dart';

part 'move.freezed.dart';

@Freezed(fromJson: false, toJson: false)
abstract class Move with _$Move {
  const factory Move({
    int? number,
    String? from,
    String? to,
    String? uci,
    String? san,
    PositionEvaluation? evaluation,
    // Piece? capturedPiece,
    // Piece? promotedPiece,
    // Piece? piece,
    // bool? enPassant,
    // bool? castling,
  }) = _Move;
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/enums/enums.dart';

part 'move.freezed.dart';

@Freezed(
  fromJson: false,
  toJson: false,
)
class Move with _$Move {
  const factory Move({
    int? number,
    String? from,
    String? to,
    String? uci,
    String? san,
    // Piece? capturedPiece,
    // Piece? promotedPiece,
    // Piece? piece,
    // bool? enPassant,
    // bool? castling,
  }) = _Move;
}

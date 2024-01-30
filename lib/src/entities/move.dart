import 'package:freezed_annotation/freezed_annotation.dart';

part 'move.freezed.dart';

@Freezed(
  fromJson: false,
  toJson: false,
)
class Move with _$Move {
  const factory Move({
    required String from,
    required String to,
  }) = _Move;
}

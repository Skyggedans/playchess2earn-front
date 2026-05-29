import 'package:freezed_annotation/freezed_annotation.dart';

part 'position_evaluation.freezed.dart';

@Freezed(fromJson: false, toJson: false)
abstract class PositionEvaluation with _$PositionEvaluation {
  const factory PositionEvaluation({
    int? cp,
    int? mate,
    int? depth,
    String? bestMove,
    String? engine,
  }) = _PositionEvaluation;
}

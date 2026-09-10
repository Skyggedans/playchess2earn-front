import 'package:freezed_annotation/freezed_annotation.dart';

part 'complaint.freezed.dart';
part 'complaint.g.dart';

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class ComplaintCreateModel with _$ComplaintCreateModel {
  const factory ComplaintCreateModel({
    required String gameId,
    required String reason,
  }) = _ComplaintCreateModel;
}

import 'package:freezed_annotation/freezed_annotation.dart';

part 'watch_pulse.freezed.dart';
part 'watch_pulse.g.dart';

@Freezed(copyWith: false, equal: false)
abstract class WatchPulseModel with _$WatchPulseModel {
  const factory WatchPulseModel({
    @JsonKey(name: 'b') @Default(0) int boards,
    @JsonKey(name: 'w') @Default(0) int watching,
    @JsonKey(name: 'v') int? verifiedToday,
  }) = _WatchPulseModel;

  factory WatchPulseModel.fromJson(Map<String, dynamic> json) =>
      _$WatchPulseModelFromJson(json);
}

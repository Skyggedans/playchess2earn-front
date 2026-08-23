import 'package:freezed_annotation/freezed_annotation.dart';

part 'watch_pulse.freezed.dart';

/// The two numbers the live-games snapshot cannot supply itself.
///
/// [boards] counts every running board on the platform, where the snapshot is
/// capped at thirty; [watching] is the headcount across the boards it did
/// publish, which is what the backend can total honestly.
@Freezed(toJson: false, fromJson: false)
abstract class WatchPulse with _$WatchPulse {
  const factory WatchPulse({@Default(0) int boards, @Default(0) int watching}) =
      _WatchPulse;
}

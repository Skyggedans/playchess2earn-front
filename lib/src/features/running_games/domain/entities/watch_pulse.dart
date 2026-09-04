import 'package:freezed_annotation/freezed_annotation.dart';

part 'watch_pulse.freezed.dart';

/// The platform-wide numbers the live-games snapshot cannot supply itself.
///
/// [boards] counts every running board on the platform, where the snapshot is
/// capped at thirty; [watching] is the headcount across the boards it did
/// publish, which is what the backend can total honestly.
///
/// [verifiedToday] is how many distinct games the fair-play detector scored
/// since 00:00 UTC. Nullable, unlike its neighbours, because the frame omits it
/// when the detector has nothing to say — and a card that prints "0 games
/// verified today" as a fact is worse than one that prints a dash.
@Freezed(toJson: false, fromJson: false)
abstract class WatchPulse with _$WatchPulse {
  const factory WatchPulse({
    @Default(0) int boards,
    @Default(0) int watching,
    int? verifiedToday,
  }) = _WatchPulse;
}

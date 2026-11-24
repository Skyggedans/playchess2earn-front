import 'package:freezed_annotation/freezed_annotation.dart';

part 'daily_activity.freezed.dart';

/// One UTC calendar day of a player's finished games, by what was at stake —
/// the bar under the profile's rating chart. Mirrors the backend
/// `ProfileActivityDayDto`.
@Freezed(fromJson: false, toJson: false)
abstract class DailyActivity with _$DailyActivity {
  const factory DailyActivity({
    /// Midnight UTC of the day the games finished on.
    required DateTime day,

    /// Played for a stake.
    required int staked,

    /// No stake, but counted for rating (a free tournament game).
    required int rated,

    /// Neither: the free games.
    required int casual,
  }) = _DailyActivity;
}

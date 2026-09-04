import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/user/domain/enums/performance_period.dart';

part 'user_performance.freezed.dart';

/// One column of the profit chart: what was netted in the slice starting at
/// [startAt].
///
/// The slices partition the window exactly, so a label is drawn from [startAt]
/// in the viewer's own zone rather than shipped from the server in English.
@Freezed(fromJson: false, toJson: false)
abstract class PerformanceBucket with _$PerformanceBucket {
  const factory PerformanceBucket({
    required DateTime startAt,
    required double net,
  }) = _PerformanceBucket;
}

/// A player's own numbers over one window. Mirrors the backend
/// `GamePerformanceDto`.
///
/// Money and games count different populations, deliberately: [games], [wins],
/// [losses] and [draws] cover every finished game including casual ones, while
/// [net], [previousNet] and [biggestWin] cover only settled staked games.
///
/// The nullable fields are nullable because "unknown" and "zero" are different
/// claims, and only the first renders as a dash: [netPct] has no meaning
/// against an empty previous window, [biggestWin] none when nothing was won,
/// and [nextTitle] none at the top of the ladder.
@Freezed(fromJson: false, toJson: false)
abstract class UserPerformance with _$UserPerformance {
  const factory UserPerformance({
    required int userId,
    required PerformancePeriod period,
    required DateTime windowStart,
    required DateTime windowEnd,
    required double net,
    required double previousNet,
    required int games,
    required int wins,
    required int losses,
    required int draws,
    required int ratingDelta,
    required int rating,
    required int currentWinStreak,
    required int bestWinStreak,
    required List<PerformanceBucket> chart,
    int? netPct,
    String? title,

    /// The floor of the tier [rating] sits in, so a progress bar can be drawn
    /// across the band without a second copy of the ladder here. Null below the
    /// bottom rung, where the band starts at zero.
    int? titleRating,
    String? nextTitle,
    int? nextTitleRating,
    double? biggestWin,
  }) = _UserPerformance;
}

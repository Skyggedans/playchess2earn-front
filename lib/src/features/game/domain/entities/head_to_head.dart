import 'package:freezed_annotation/freezed_annotation.dart';

part 'head_to_head.freezed.dart';

/// Every board two players have finished against each other.
///
/// [whiteScore] and [blackScore] are fractional because a draw is worth half a
/// point to each, and they count every meeting — [boards] says how many that
/// is, which is more than [rounds] lists.
@Freezed(fromJson: false, toJson: false)
abstract class HeadToHead with _$HeadToHead {
  const factory HeadToHead({
    String? whiteNickname,
    String? blackNickname,
    @Default(0.0) double whiteScore,
    @Default(0.0) double blackScore,
    @Default(0) int boards,
    @Default(<HeadToHeadRound>[]) List<HeadToHeadRound> rounds,
  }) = _HeadToHead;
}

/// One past board, in the watched game's colours rather than its own.
///
/// The rating fields are null for a casual board and for every board played
/// before the server began recording them — the panel shows those as `—`
/// rather than inventing a number.
@Freezed(fromJson: false, toJson: false)
abstract class HeadToHeadRound with _$HeadToHeadRound {
  const factory HeadToHeadRound({
    required String gameId,
    required int roundNumber,
    DateTime? playedAt,
    @Default(0.5) double whiteScore,
    int? whiteRatingAfter,
    int? whiteRatingDelta,
    int? blackRatingAfter,
    int? blackRatingDelta,
  }) = _HeadToHeadRound;
}

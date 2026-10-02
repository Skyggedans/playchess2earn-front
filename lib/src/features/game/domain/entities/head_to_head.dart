import 'package:freezed_annotation/freezed_annotation.dart';

part 'head_to_head.freezed.dart';

/// Every board two players have finished against each other.
///
/// [whiteScore] and [blackScore] count the wins of every meeting — a draw and
/// a voided or annulled round count for nobody (EG-445) — [boards] says how
/// many boards that is, which is more than [rounds] lists.
/// [matchWhiteScore] and [matchBlackScore] are the same count for the match
/// being watched alone, null from a server that does not send them.
@Freezed(fromJson: false, toJson: false)
abstract class HeadToHead with _$HeadToHead {
  const factory HeadToHead({
    String? whiteNickname,
    String? blackNickname,
    @Default(0.0) double whiteScore,
    @Default(0.0) double blackScore,
    int? matchWhiteScore,
    int? matchBlackScore,
    @Default(0) int boards,
    @Default(<HeadToHeadRound>[]) List<HeadToHeadRound> rounds,
  }) = _HeadToHead;
}

/// One past board, in the watched game's colours rather than its own.
///
/// The rating fields are null for a casual board and for every board played
/// before the server began recording them — the panel shows those as `—`
/// rather than inventing a number. [isAnnulled] marks a board won by a player
/// a fair-play verdict found guilty: listed, counted for nobody.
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
    @Default(false) bool isAnnulled,
  }) = _HeadToHeadRound;
}

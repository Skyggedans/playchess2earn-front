import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

part 'watch_highlights.freezed.dart';

/// The hub's side rail: what today's money has been doing.
///
/// Two boards over two windows, because they answer different questions —
/// pools cover the last 24 hours plus everything still running, earnings reset
/// at midnight UTC.
@Freezed(toJson: false, fromJson: false)
abstract class WatchHighlights with _$WatchHighlights {
  const factory WatchHighlights({
    @Default(<WatchPoolRow>[]) List<WatchPoolRow> topPools,
    @Default(<WatchEarnerRow>[]) List<WatchEarnerRow> topEarners,
  }) = _WatchHighlights;
}

@Freezed(toJson: false, fromJson: false)
abstract class WatchPoolRow with _$WatchPoolRow {
  const factory WatchPoolRow({
    required int rank,
    required String gameId,
    required GameVariant variant,
    required double pool,

    /// Whether the board is still being played — the only kind you can go and
    /// watch, and the only kind that gets a LIVE badge.
    required bool isLive,
    String? whiteNickname,
    String? blackNickname,

    /// Which side the computer plays (EG-883).
    @Default(false) bool whiteIsBot,
    @Default(false) bool blackIsBot,
  }) = _WatchPoolRow;
}

@Freezed(toJson: false, fromJson: false)
abstract class WatchEarnerRow with _$WatchEarnerRow {
  const factory WatchEarnerRow({
    required int rank,
    required int userId,
    required String nickname,
    required int games,
    required int wins,
    required double profit,
    String? avatarUrl,
  }) = _WatchEarnerRow;

  const WatchEarnerRow._();

  /// Derived rather than sent: two numbers on the wire cannot disagree with
  /// each other the way a number and a rounded percentage can.
  int get winPercent => games == 0 ? 0 : (wins * 100 / games).round();
}

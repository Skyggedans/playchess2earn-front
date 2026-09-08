import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'players_top_earners.freezed.dart';

/// The catalog's weekly money rail.
///
/// May carry fewer than six rows, or none: the board keeps only players who are
/// actually up on the week, so a quiet week is a short rail rather than a padded
/// one.
@Freezed(fromJson: false, toJson: false)
abstract class PlayersTopEarners with _$PlayersTopEarners {
  const factory PlayersTopEarners({
    /// The window this covers, as the opaque label the backend sent.
    required String period,
    required IList<PlayerEarnerRow> rows,
  }) = _PlayersTopEarners;
}

/// One row of the weekly rail.
@Freezed(fromJson: false, toJson: false)
abstract class PlayerEarnerRow with _$PlayerEarnerRow {
  const factory PlayerEarnerRow({
    required int rank,
    required int userId,
    required String nickname,
    required String? avatarUrl,
    required String? country,
    required String? title,
    required int games,
    required int wins,

    /// Net winnings inside the window. Always positive — the board keeps only
    /// players who are up.
    required double earned,

    /// This window minus the one before it. Negative when they are cooling off.
    required double delta,
  }) = _PlayerEarnerRow;

  const PlayerEarnerRow._();

  /// Derived rather than sent, so the percentage and the counts behind it can
  /// never disagree.
  int get winPercent => games == 0 ? 0 : (wins * 100 / games).round();
}

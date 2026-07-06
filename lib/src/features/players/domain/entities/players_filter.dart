import 'package:freezed_annotation/freezed_annotation.dart';

part 'players_filter.freezed.dart';

/// A player tier used by the filter chips — mirrors the backend `PlayerTitle`
/// (derived from rating). [wire] is the value sent to / received from the API.
enum PlayerTitle {
  gm('GM'),
  im('IM'),
  fm('FM'),
  cm('CM');

  const PlayerTitle(this.wire);

  final String wire;

  static PlayerTitle? fromWire(String? value) =>
      value == null ? null : values.where((t) => t.wire == value).firstOrNull;
}

/// A time-control filter chip — mirrors the backend `Speed` (subset).
enum PlayerSpeed {
  bullet('BULLET', 'Bullet'),
  blitz('BLITZ', 'Blitz'),
  rapid('RAPID', 'Rapid');

  const PlayerSpeed(this.wire, this.label);

  final String wire;
  final String label;
}

/// A stake band a player has played at — mirrors the backend `StakeBucket`.
enum StakeBucket {
  s5('5', '5'),
  s10('10', '10'),
  s25('25', '25'),
  s50('50', '50+');

  const StakeBucket(this.wire, this.label);

  final String wire;
  final String label;
}

/// The status-segment selection. [online] is "connected but not in a game".
enum PlayerStatusFilter { all, online, playing }

/// Full leaderboard rating span; also the rating-slider bounds.
const int playersRatingMin = 800;
const int playersRatingMax = 2900;

/// The left-rail filter selection. Empty sets / nulls mean "no constraint".
@Freezed(fromJson: false, toJson: false)
abstract class PlayerFilter with _$PlayerFilter {
  const factory PlayerFilter({
    @Default(playersRatingMin) int ratingMin,
    @Default(playersRatingMax) int ratingMax,
    String? country,
    String? search,
    @Default(PlayerStatusFilter.all) PlayerStatusFilter status,
    @Default(<PlayerTitle>{}) Set<PlayerTitle> titles,
    @Default(<PlayerSpeed>{}) Set<PlayerSpeed> speeds,
    @Default(<StakeBucket>{}) Set<StakeBucket> stakes,
  }) = _PlayerFilter;

  const PlayerFilter._();

  /// Whether any filter dimension is active (drives the Reset affordance and the
  /// filter-count badge).
  bool get isActive =>
      ratingMin != playersRatingMin ||
      ratingMax != playersRatingMax ||
      (country != null && country!.isNotEmpty) ||
      (search != null && search!.isNotEmpty) ||
      status != PlayerStatusFilter.all ||
      titles.isNotEmpty ||
      speeds.isNotEmpty ||
      stakes.isNotEmpty;
}

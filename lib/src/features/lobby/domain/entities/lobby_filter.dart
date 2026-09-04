import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

part 'lobby_filter.freezed.dart';

/// What the lobby is being asked to show.
///
/// Every field is a question for the server, not a sieve over the page already
/// fetched. Filtering in the widget looked right on page one and lied
/// everywhere else: a "Bullet" chip hid fifteen of sixteen rows while the header
/// still said "45 games waiting", and the pager counted the survivors.
///
/// [speed] is a range over `time + 40 * increment`, which is why it cannot be
/// expressed as a [time] the way an exact "3+2" can.
@Freezed(fromJson: false, toJson: false)
abstract class LobbyFilter with _$LobbyFilter {
  const factory LobbyFilter({
    GameVariant? variant,
    GameSpeedClass? speed,
    Duration? time,
    Duration? timeIncrement,
    double? stake,
    bool? isRecordable,
  }) = _LobbyFilter;

  const LobbyFilter._();

  /// Nothing is being asked, so nothing is sent.
  bool get isEmpty =>
      variant == null &&
      speed == null &&
      time == null &&
      timeIncrement == null &&
      stake == null &&
      isRecordable == null;

  /// How many questions are on — the badge on the filter button.
  ///
  /// A time control counts once however it was expressed: base and increment
  /// are one control, and "2" beside the gear for a single "3+2" would read as
  /// two separate filters.
  int get activeCount => [
    variant != null,
    speed != null,
    time != null || timeIncrement != null,
    stake != null,
    isRecordable != null,
  ].where((isOn) => isOn).length;
}

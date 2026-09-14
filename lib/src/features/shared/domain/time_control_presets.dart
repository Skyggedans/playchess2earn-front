import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';

/// Popular `base + increment` presets (minutes, seconds) — the one vocabulary
/// the create-game form and the tournament wizard offer.
///
/// Ordered by estimated length, so a flat row reads bullet to classical and a
/// grouped one keeps that order within each bucket. Every
/// [GameSpeedClass] bucket has at least two entries: a heading over a lone
/// chip looks like a mistake.
const popularTimeControls = <(int minutes, int incrementSeconds)>[
  (1, 0),
  (2, 1),
  (3, 0),
  (3, 2),
  (5, 0),
  (10, 0),
  (15, 10),
  (30, 0),
  (30, 20),
];

/// The presets that land in [speed]'s bucket, in [popularTimeControls] order.
///
/// Grouping is derived from [GameSpeedClass.fromTimeControl] rather than
/// stored, so the list and the bucketing can never disagree.
List<(int minutes, int incrementSeconds)> popularTimeControlsOf(
  GameSpeedClass speed,
) => popularTimeControls
    .where(
      (preset) => GameSpeedClass.fromTimeControl(preset.$1, preset.$2) == speed,
    )
    .toList();

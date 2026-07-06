import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';

/// The non-classic variants surfaced as profile game-mode tabs, in the order
/// the mockup lists them. Sourced from [GameVariant] so adding a variant to the
/// game feature flows here (and trips a switch warning in [variantModeKey])
/// instead of being silently missed.
const List<GameVariant> profileVariantModes = [
  GameVariant.crazyHouse,
  GameVariant.chess960,
  GameVariant.kingOfTheHill,
  GameVariant.threeCheck,
  GameVariant.antiChess,
  GameVariant.atomic,
  GameVariant.horde,
  GameVariant.racingKings,
];

/// Stable mode key for a speed bucket — also the `gameModeIcon` lookup key and
/// the Games-tab filter value.
String speedModeKey(GameSpeedClass speed) => switch (speed) {
  .bullet => 'Bullet',
  .blitz => 'Blitz',
  .rapid => 'Rapid',
  .classical => 'Classic',
};

/// Stable mode key for a variant. Classic collapses to its speed bucket, so it
/// never reaches the tabs as a variant.
String variantModeKey(GameVariant variant) => switch (variant) {
  .crazyHouse => 'Crazyhouse',
  .chess960 => 'Chess960',
  .kingOfTheHill => 'King of the Hill',
  .threeCheck => 'Three-check',
  .antiChess => 'Antichess',
  .atomic => 'Atomic',
  .horde => 'Horde',
  .racingKings => 'Racing Kings',
  .classic => 'Classic',
};

/// The stable "all modes" key used by the profile mode tabs and filters. Like
/// the other mode keys it is a selection/icon identifier, not UI text — the
/// localized display names live in the `user.profile.modes` i18n map.
const String allModeKey = 'All';

/// The Games-tab filter keys: `All`, then each speed bucket, then each
/// non-classic variant — all derived from the game enums, not a hardcoded list.
final List<String> gameModeFilters = [
  allModeKey,
  for (final speed in GameSpeedClass.values) speedModeKey(speed),
  for (final variant in profileVariantModes) variantModeKey(variant),
];

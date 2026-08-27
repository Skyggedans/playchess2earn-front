import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';

/// The emblem drawn inside a medal's disc, one per trophy.
enum TrophyEmblem {
  climber,
  flame,
  sword,
  infinity,
  grid,
  moon,
  coin,
  diamond,
  chartUp,
  ticket,
  podium,
  cup,
  people,
  duo,
  swords,
  personPlus,
  shieldCheck,
  handshake,
  gavel,
}

const Map<TrophyKey, TrophyEmblem> _emblems = {
  TrophyKey.climber: .climber,
  TrophyKey.streak: .flame,
  TrophyKey.giantKiller: .sword,
  TrophyKey.marathon: .infinity,
  TrophyKey.allRounder: .grid,
  TrophyKey.nightOwl: .moon,
  TrophyKey.firstCash: .coin,
  TrophyKey.highRoller: .diamond,
  TrophyKey.comeback: .chartUp,
  TrophyKey.debut: .ticket,
  TrophyKey.podium: .podium,
  TrophyKey.champion: .cup,
  TrophyKey.circle: .people,
  TrophyKey.duo: .duo,
  TrophyKey.rivalry: .swords,
  TrophyKey.recruiter: .personPlus,
  TrophyKey.cleanHands: .shieldCheck,
  TrophyKey.goodSport: .handshake,
  TrophyKey.juror: .gavel,
};

TrophyEmblem emblemFor(TrophyKey key) => _emblems[key] ?? .cup;

/// The rarity hues.
///
/// These live here rather than in [Palette], which deliberately holds only the
/// two brand swatches plus the two semantic status colours — the same call
/// `ReputationBandUi` makes for its band hues. Legendary references the brand
/// gold rather than re-stating its hex.
const Map<TrophyRarity, Color> rarityColors = {
  TrophyRarity.common: Color(0xFF9AA3C7),
  TrophyRarity.rare: Color(0xFF3FB9D6),
  TrophyRarity.epic: Color(0xFFB06EF0),
  TrophyRarity.legendary: Palette.yellow,
};

/// The metallic ramps the medal disc is filled with (top, middle, bottom).
const Map<TrophyTier, List<Color>> tierRamp = {
  TrophyTier.bronze: [Color(0xFFF0B07A), Color(0xFFCD7F4B), Color(0xFF8A4F28)],
  TrophyTier.silver: [Color(0xFFFFFFFF), Color(0xFFC7CCD6), Color(0xFF8A90A3)],
  TrophyTier.gold: [Color(0xFFFFF0BD), Color(0xFFE8C266), Color(0xFFBB8A2E)],
};

/// The disc of a trophy the player cannot earn — drained of its metal.
const List<Color> lockedRamp = [
  Color(0xFF3A4368),
  Color(0xFF2A3358),
  Color(0xFF1D2444),
];

/// The tier label's colour: the ramp's midtone, which reads on the card.
const Map<TrophyTier, Color> tierLabelColors = {
  TrophyTier.bronze: Color(0xFFCD7F4B),
  TrophyTier.silver: Color(0xFFC7CCD6),
  TrophyTier.gold: Color(0xFFE8C266),
};

/// The emblem's ink on a light (silver/gold/untiered) disc.
const Color medalInkDark = Color(0xFF1A1330);

/// The emblem's ink on a bronze disc.
const Color medalInkLight = Color(0xFFFFFFFF);

/// Trophies whose values are money and want a currency prefix.
///
/// An explicit set rather than sniffing the unit string for a `$`, which is what
/// the mockup did: the unit is translated copy, and "выиграно" contains no
/// dollar sign. Sniffing would have quietly stopped working in every non-English
/// locale.
const Set<TrophyKey> currencyTrophies = {TrophyKey.highRoller};

/// The category filter chips, in display order. A null [category] is "All".
const List<({String key, TrophyCategory? category})> trophyCategoryFilters = [
  (key: 'all', category: null),
  (key: 'mastery', category: .mastery),
  (key: 'grind', category: .grind),
  (key: 'earnings', category: .earnings),
  (key: 'tournaments', category: .tournaments),
  (key: 'social', category: .social),
  (key: 'fairplay', category: .fairplay),
];

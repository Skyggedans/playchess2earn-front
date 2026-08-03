import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/user/data/models/trophy.dart';
import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';

import 'trophy_mapper.auto_mappr.dart';

@AutoMappr([MapType<TrophyModel, Trophy>()], converters: _trophyConverters)
class TrophyMapper extends $TrophyMapper {}

const _trophyConverters = [
  TypeConverter<TrophyModelKey, TrophyKey>(decodeTrophyKey),
  TypeConverter<TrophyModelCategory, TrophyCategory>(decodeTrophyCategory),
  TypeConverter<TrophyModelRarity, TrophyRarity>(decodeTrophyRarity),
  TypeConverter<TrophyModelLock, TrophyLock>(decodeTrophyLock),
];

/// Maps a wire key onto its entity twin. [TrophyModelKey.UNKNOWN] has no twin —
/// callers must drop those rows before converting; see [isKnownTrophy].
TrophyKey decodeTrophyKey(TrophyModelKey wire) => switch (wire) {
  .CLIMBER => .climber,
  .STREAK => .streak,
  .GIANT_KILLER => .giantKiller,
  .MARATHON => .marathon,
  .ALL_ROUNDER => .allRounder,
  .NIGHT_OWL => .nightOwl,
  .FIRST_CASH => .firstCash,
  .HIGH_ROLLER => .highRoller,
  .COMEBACK => .comeback,
  .DEBUT => .debut,
  .PODIUM => .podium,
  .CHAMPION => .champion,
  .CIRCLE => .circle,
  .DUO => .duo,
  .RIVALRY => .rivalry,
  .RECRUITER => .recruiter,
  .CLEAN_HANDS => .cleanHands,
  .GOOD_SPORT => .goodSport,
  .JUROR => .juror,
  .UNKNOWN => throw ArgumentError(
    'UNKNOWN trophy key must be filtered out before mapping',
  ),
};

TrophyCategory decodeTrophyCategory(TrophyModelCategory wire) => switch (wire) {
  .MASTERY => .mastery,
  .GRIND => .grind,
  .EARNINGS => .earnings,
  .TOURNAMENTS => .tournaments,
  .SOCIAL => .social,
  .FAIRPLAY => .fairplay,
};

TrophyRarity decodeTrophyRarity(TrophyModelRarity wire) => switch (wire) {
  .COMMON => .common,
  .RARE => .rare,
  .EPIC => .epic,
  .LEGENDARY => .legendary,
};

TrophyLock decodeTrophyLock(TrophyModelLock wire) => switch (wire) {
  .COMING_SOON => .comingSoon,
  .MODERATOR_ONLY => .moderatorOnly,
};

/// Whether this build knows [model]'s key.
///
/// A trophy added to the backend after this app shipped arrives as
/// [TrophyModelKey.UNKNOWN]: it has no name or description in our i18n, so it is
/// skipped rather than rendered blank — and skipping one is a far better failure
/// than throwing away the whole tab.
bool isKnownTrophy(TrophyModel model) => model.key != TrophyModelKey.UNKNOWN;

Trophy trophyModelToEntity(TrophyModel source) =>
    TrophyMapper().convert<TrophyModel, Trophy>(source);

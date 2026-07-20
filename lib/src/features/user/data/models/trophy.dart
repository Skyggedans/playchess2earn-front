// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'trophy.freezed.dart';
part 'trophy.g.dart';

/// Mirrors the backend `TrophyKey`.
///
/// [UNKNOWN] has no backend twin: it is the landing spot for a key this build
/// has never heard of. Without it json_serializable throws on an unrecognised
/// enum value, so a server that adds a 20th trophy would blank the whole tab on
/// every older client. The mapper drops UNKNOWN instead.
enum TrophyKeyModel {
  CLIMBER,
  STREAK,
  GIANT_KILLER,
  MARATHON,
  ALL_ROUNDER,
  NIGHT_OWL,
  FIRST_CASH,
  HIGH_ROLLER,
  COMEBACK,
  DEBUT,
  PODIUM,
  CHAMPION,
  CIRCLE,
  DUO,
  RIVALRY,
  RECRUITER,
  CLEAN_HANDS,
  GOOD_SPORT,
  JUROR,
  UNKNOWN,
}

/// Mirrors the backend `TrophyCategory`.
enum TrophyCategoryModel {
  MASTERY,
  GRIND,
  EARNINGS,
  TOURNAMENTS,
  SOCIAL,
  FAIRPLAY,
}

/// Mirrors the backend `TrophyRarity`.
enum TrophyRarityModel { COMMON, RARE, EPIC, LEGENDARY }

/// Mirrors the backend `TrophyLock`.
enum TrophyLockModel { COMING_SOON, MODERATOR_ONLY }

/// Wire model for `GET /user/{userId}/trophies` — mirrors the backend
/// `TrophyDto`.
@Freezed(copyWith: false, equal: false)
abstract class TrophyModel with _$TrophyModel {
  const factory TrophyModel({
    @JsonKey(unknownEnumValue: TrophyKeyModel.UNKNOWN)
    required TrophyKeyModel key,
    required TrophyCategoryModel category,
    required TrophyRarityModel rarity,
    required List<int> tiers,
    required List<int> xp,
    required bool single,
    required int have,
    String? rival,
    TrophyLockModel? lock,
  }) = _TrophyModel;

  factory TrophyModel.fromJson(Map<String, dynamic> json) =>
      _$TrophyModelFromJson(json);
}

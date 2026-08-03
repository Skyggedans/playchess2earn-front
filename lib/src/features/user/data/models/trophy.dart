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
enum TrophyModelKey {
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
enum TrophyModelCategory {
  MASTERY,
  GRIND,
  EARNINGS,
  TOURNAMENTS,
  SOCIAL,
  FAIRPLAY,
}

/// Mirrors the backend `TrophyRarity`.
enum TrophyModelRarity { COMMON, RARE, EPIC, LEGENDARY }

/// Mirrors the backend `TrophyLock`.
enum TrophyModelLock { COMING_SOON, MODERATOR_ONLY }

/// Wire model for `GET /user/{userId}/trophies` — mirrors the backend
/// `TrophyDto`.
@Freezed(copyWith: false, equal: false)
abstract class TrophyModel with _$TrophyModel {
  const factory TrophyModel({
    @JsonKey(unknownEnumValue: TrophyModelKey.UNKNOWN)
    required TrophyModelKey key,
    required TrophyModelCategory category,
    required TrophyModelRarity rarity,
    required List<int> tiers,
    required List<int> xp,
    required bool single,
    required int have,
    String? rival,
    TrophyModelLock? lock,
  }) = _TrophyModel;

  factory TrophyModel.fromJson(Map<String, dynamic> json) =>
      _$TrophyModelFromJson(json);
}

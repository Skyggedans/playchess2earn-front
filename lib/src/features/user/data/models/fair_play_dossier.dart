// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'fair_play_dossier.freezed.dart';
part 'fair_play_dossier.g.dart';

/// Wire model for the detector's full working — mirrors `FairPlayDossierDto`.
///
/// Moderator-only, and while a case is open, panel-only. Everything numeric
/// about a fair-play measurement lives here and nowhere else: the public case
/// text is deliberately digit-free so this can carry the digits.
@Freezed(copyWith: false, equal: false)
abstract class FairPlayDossierModel with _$FairPlayDossierModel {
  const factory FairPlayDossierModel({
    required String nickname,
    required int modelVersion,
    double? aggregateRisk,
    required int gamesConsidered,
    required int gamesOverFloor,
    required List<FairPlayDossierGameModel> games,
  }) = _FairPlayDossierModel;

  factory FairPlayDossierModel.fromJson(Map<String, dynamic> json) =>
      _$FairPlayDossierModelFromJson(json);
}

/// Wire model for one measured game — mirrors `FairPlayGameDto`.
@Freezed(copyWith: false, equal: false)
abstract class FairPlayDossierGameModel with _$FairPlayDossierGameModel {
  const factory FairPlayDossierGameModel({
    required String gameId,
    required int roundNumber,
    required GameModelSide side,
    int? playedAt,
    required GameModelVariant variant,
    required GameModelSpeed speed,
    double? stake,
    required bool recorded,
    int? rating,
    int? opponentRating,
    double? risk,
    required double contextWeight,

    /// True when the game could not support a score at all; [reason] says why.
    required bool insufficient,
    String? reason,
    String? engine,
    String? engineVersion,
    int? moveTimeMs,
    required int totalPlies,
    required int scoredPlies,
    required int criticalPlies,
    required List<FairPlaySignalModel> signals,
    @Default(<FairPlayPlyModel>[]) List<FairPlayPlyModel> plies,
  }) = _FairPlayDossierGameModel;

  factory FairPlayDossierGameModel.fromJson(Map<String, dynamic> json) =>
      _$FairPlayDossierGameModelFromJson(json);
}

/// Wire model for one signal — mirrors `FairPlaySignalDto`.
@Freezed(copyWith: false, equal: false)
abstract class FairPlaySignalModel with _$FairPlaySignalModel {
  const factory FairPlaySignalModel({
    required String name,
    double? score,
    required double weight,
    required String plainLanguage,

    /// How many moves the score rests on. Shown beside every score on purpose:
    /// "12 of 12" and "40 of 48" are different claims.
    int? sampleSize,
    @Default(<String, double?>{}) Map<String, double?> measurements,
  }) = _FairPlaySignalModel;

  factory FairPlaySignalModel.fromJson(Map<String, dynamic> json) =>
      _$FairPlaySignalModelFromJson(json);
}

/// Wire model for one ply of raw detail — mirrors `FairPlayPlyDto`.
@Freezed(copyWith: false, equal: false)
abstract class FairPlayPlyModel with _$FairPlayPlyModel {
  const factory FairPlayPlyModel({
    required int ply,
    double? difficulty,
    int? thinkMs,
    bool? matched,
    int? cpLoss,
    bool? usable,
  }) = _FairPlayPlyModel;

  factory FairPlayPlyModel.fromJson(Map<String, dynamic> json) =>
      _$FairPlayPlyModelFromJson(json);
}

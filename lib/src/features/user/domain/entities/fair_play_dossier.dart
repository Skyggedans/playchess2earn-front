import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';

part 'fair_play_dossier.freezed.dart';

/// The detector's working behind one accused player.
///
/// The only place in the client where a fair-play measurement appears as a
/// number. The public case text carries none by design — publishing thresholds
/// would tell a cheat exactly what to stay under — so a panel being asked to
/// end an account reads this instead.
///
/// The per-ply detail the wire carries is deliberately not modelled here: it
/// exists for a chart that does not exist yet, and an entity field nothing
/// renders is a promise the screen does not keep.
@Freezed(fromJson: false, toJson: false)
abstract class FairPlayDossier with _$FairPlayDossier {
  const factory FairPlayDossier({
    required String nickname,
    required int modelVersion,

    /// The combined reading, or null when nothing scored well enough to combine.
    double? aggregateRisk,
    required int gamesConsidered,
    required int gamesOverFloor,
    required List<FairPlayDossierGame> games,
  }) = _FairPlayDossier;
}

/// One measured game.
@Freezed(fromJson: false, toJson: false)
abstract class FairPlayDossierGame with _$FairPlayDossierGame {
  const factory FairPlayDossierGame({
    required String gameId,
    required int roundNumber,
    required GameSide side,
    DateTime? playedAt,
    required GameVariant variant,
    required GameSpeedClass speed,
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
    required List<FairPlaySignal> signals,
  }) = _FairPlayDossierGame;
}

/// One signal, with the numbers behind it and a plain-language reading.
@Freezed(fromJson: false, toJson: false)
abstract class FairPlaySignal with _$FairPlaySignal {
  const factory FairPlaySignal({
    required String name,
    double? score,
    required double weight,
    required String plainLanguage,

    /// How many moves the score rests on. Rendered beside every score, because
    /// "agreed on 12 of 12" and "on 40 of 48" are different claims and a panel
    /// that cannot see which one it is being shown cannot weigh it.
    int? sampleSize,
    @Default(<String, double?>{}) Map<String, double?> measurements,
  }) = _FairPlaySignal;
}

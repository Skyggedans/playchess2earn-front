import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/data/models/fair_play_dossier.dart';
import 'package:playchess2earn/src/features/user/domain/entities/fair_play_dossier.dart';

import 'fair_play_dossier_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<FairPlayDossierModel, FairPlayDossier>(),
  MapType<FairPlayDossierGameModel, FairPlayDossierGame>(
    fields: [Field('playedAt', custom: FairPlayDossierMapper.playedAt)],
  ),
  MapType<FairPlaySignalModel, FairPlaySignal>(),
], converters: _dossierConverters)
class FairPlayDossierMapper extends $FairPlayDossierMapper {
  /// Null survives as null: a game whose timestamp was never kept must not
  /// claim to have been played at the epoch.
  static DateTime? playedAt(FairPlayDossierGameModel model) {
    final at = model.playedAt;

    if (at == null) return null;

    return DateTime.fromMillisecondsSinceEpoch(at);
  }
}

const _dossierConverters = [
  TypeConverter<GameModelVariant, GameVariant>(decodeGameVariant),
  TypeConverter<GameModelSpeed, GameSpeedClass>(decodeGameSpeed),
  TypeConverter<GameModelSide, GameSide>(decodeGameSide),
];

FairPlayDossier fairPlayDossierModelToEntity(FairPlayDossierModel source) =>
    FairPlayDossierMapper().convert<FairPlayDossierModel, FairPlayDossier>(
      source,
    );

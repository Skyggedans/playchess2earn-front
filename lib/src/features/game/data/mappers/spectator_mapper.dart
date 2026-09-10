import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/data/models/spectator.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';

import 'spectator_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<SpectatorModel, Spectator>(),
  MapType<GameAudienceModel, GameAudience>(
    fields: [Field('spectators', custom: SpectatorMapper.spectators)],
  ),
])
class SpectatorMapper extends $SpectatorMapper {
  /// The list arrives mutable and lands immutable; auto_mappr does not bridge
  /// the two collection types on its own.
  static IList<Spectator> spectators(GameAudienceModel model) =>
      model.spectators.map(spectatorModelToEntity).toList().lock;
}

Spectator spectatorModelToEntity(SpectatorModel source) =>
    SpectatorMapper().convert<SpectatorModel, Spectator>(source);

GameAudience gameAudienceModelToEntity(GameAudienceModel source) =>
    SpectatorMapper().convert<GameAudienceModel, GameAudience>(source);

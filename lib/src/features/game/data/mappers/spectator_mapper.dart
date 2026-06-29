import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/game/data/models/spectator.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';

import 'spectator_mapper.auto_mappr.dart';

@AutoMappr([MapType<SpectatorModel, Spectator>()])
class SpectatorMapper extends $SpectatorMapper {}

Spectator spectatorModelToEntity(SpectatorModel source) =>
    SpectatorMapper().convert<SpectatorModel, Spectator>(source);

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/converters.dart';

import 'lobby_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<GameModel, Game>(
    fields: [
      Field('opponentRatingRangeMin', from: 'ratingRangeMin'),
      Field('opponentRatingRangeMax', from: 'ratingRangeMax'),
    ],
  ),
  MapType<StompGameModel, Game>(
    fields: [
      Field('opponentRatingRangeMin', from: 'ratingRangeMin'),
      Field('opponentRatingRangeMax', from: 'ratingRangeMax'),
    ],
  ),
  MapType<Game, CreateGameRequest>(
    fields: [
      Field('ratingRangeMin', from: 'opponentRatingRangeMin'),
      Field('ratingRangeMax', from: 'opponentRatingRangeMax'),
      Field('createdAt', ignore: true),
    ],
  ),
  MapType<LobbyResponse, Lobby>(
    fields: [Field('filteredTopic', from: 'topicFilterName')],
  ),
], converters: featureConverters)
class LobbyMapper extends $LobbyMapper {}

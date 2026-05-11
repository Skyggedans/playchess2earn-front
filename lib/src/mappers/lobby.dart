import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';

import 'lobby.auto_mappr.dart';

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
], converters: converters)
class LobbyMapper extends $LobbyMapper {}

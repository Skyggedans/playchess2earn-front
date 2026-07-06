import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/data/models/user_rating.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';

import 'user_rating_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<UserRatingModel, UserRating>(
    fields: [Field('lastPlayedAt', custom: UserRatingMapper.lastPlayedAt)],
  ),
  MapType<RatingHistoryPointModel, RatingHistoryPoint>(
    fields: [Field('at', custom: UserRatingMapper.at)],
  ),
], converters: _userRatingConverters)
class UserRatingMapper extends $UserRatingMapper {
  static DateTime? lastPlayedAt(UserRatingModel model) =>
      model.lastPlayedAt == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(model.lastPlayedAt!);

  static DateTime at(RatingHistoryPointModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.createdAt);
}

const _userRatingConverters = [
  TypeConverter<GameModelVariant, GameVariant>(decodeGameVariant),
  TypeConverter<GameModelSpeed, GameSpeedClass>(decodeGameSpeed),
];

UserRating userRatingModelToEntity(UserRatingModel source) =>
    UserRatingMapper().convert<UserRatingModel, UserRating>(source);

RatingHistoryPoint ratingHistoryPointModelToEntity(
  RatingHistoryPointModel source,
) =>
    UserRatingMapper().convert<RatingHistoryPointModel, RatingHistoryPoint>(
      source,
    );

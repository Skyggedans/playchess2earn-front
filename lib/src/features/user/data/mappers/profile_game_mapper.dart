import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/data/models/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';

import 'profile_game_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ProfileGameModel, ProfileGame>(
    fields: [Field('playedAt', custom: ProfileGameMapper.playedAt)],
  ),
], converters: _profileGameConverters)
class ProfileGameMapper extends $ProfileGameMapper {
  static DateTime playedAt(ProfileGameModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.playedAt);
}

const _profileGameConverters = [
  TypeConverter<GameModelVariant, GameVariant>(decodeGameVariant),
  TypeConverter<GameModelSpeed, GameSpeedClass>(decodeGameSpeed),
  TypeConverter<GameModelSide, GameSide>(decodeGameSide),
];

ProfileGame profileGameModelToEntity(ProfileGameModel source) =>
    ProfileGameMapper().convert<ProfileGameModel, ProfileGame>(source);

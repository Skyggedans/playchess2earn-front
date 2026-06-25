import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/game/integration/enums.dart';
import 'package:playchess2earn/src/features/game/integration/game_adapter.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/user/data/models/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';

import 'profile_game_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ProfileGameModel, ProfileGame>(
    fields: [
      Field('side', custom: ProfileGameMapper.side),
      Field('result', custom: ProfileGameMapper.result),
      Field('playedAt', custom: ProfileGameMapper.playedAt),
    ],
  ),
], converters: _profileGameConverters)
class ProfileGameMapper extends $ProfileGameMapper {
  static GameSide side(ProfileGameModel model) => model.white ? .white : .black;

  static ProfileGameResult result(ProfileGameModel model) =>
      switch (model.result) {
        'WIN' => .win,
        'LOSS' => .loss,
        _ => .draw,
      };

  static DateTime playedAt(ProfileGameModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.playedAt);
}

const _profileGameConverters = [
  TypeConverter<GameModelVariant, GameVariant>(decodeGameVariant),
];

ProfileGame profileGameModelToEntity(ProfileGameModel source) =>
    ProfileGameMapper().convert<ProfileGameModel, ProfileGame>(source);

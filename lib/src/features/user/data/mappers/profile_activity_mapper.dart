import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/data/models/profile_activity.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_activity.dart';

import 'profile_activity_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ProfileActivityModel, ProfileActivity>(
    fields: [Field('at', custom: ProfileActivityMapper.at)],
  ),
  MapType<ProfileActivityCountsModel, ProfileActivityCounts>(),
  MapType<UserEarningsModel, UserEarnings>(),
], converters: _profileActivityConverters)
class ProfileActivityMapper extends $ProfileActivityMapper {
  static DateTime at(ProfileActivityModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.at);
}

const _profileActivityConverters = [
  TypeConverter<ProfileActivityModelKind, ProfileActivityKind>(
    decodeProfileActivityKind,
  ),
  TypeConverter<GameModelSpeed, GameSpeedClass>(decodeGameSpeed),
];

ProfileActivityKind decodeProfileActivityKind(ProfileActivityModelKind wire) =>
    switch (wire) {
      .GAMES_PLAYED => .gamesPlayed,
      .TOURNAMENT_PRIZE => .tournamentPrize,
      .REFERRAL_BONUS => .referralBonus,
      .MISSION_REWARD => .missionReward,
      .FAIRPLAY_REFUND => .fairPlayRefund,
      .DEPOSIT => .deposit,
      .REPUTATION => .reputation,
      .UNKNOWN => .unknown,
    };

ProfileActivity profileActivityModelToEntity(ProfileActivityModel source) =>
    ProfileActivityMapper().convert<ProfileActivityModel, ProfileActivity>(
      source,
    );

UserEarnings userEarningsModelToEntity(UserEarningsModel source) =>
    ProfileActivityMapper().convert<UserEarningsModel, UserEarnings>(source);

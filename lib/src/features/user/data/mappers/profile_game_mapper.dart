import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/data/models/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/enums/profile_game_conclusion_reason.dart';

import 'profile_game_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ProfileGameModel, ProfileGame>(
    fields: [
      Field('playedAt', custom: ProfileGameMapper.playedAt),
      Field(
        'fairPlayRefundPaidAt',
        custom: ProfileGameMapper.fairPlayRefundPaidAt,
      ),
    ],
  ),
], converters: _profileGameConverters)
class ProfileGameMapper extends $ProfileGameMapper {
  static DateTime playedAt(ProfileGameModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.playedAt);

  /// Absent for every game without a refund, and from a backend that predates
  /// the field — either way it must stay null, never become the epoch.
  static DateTime? fairPlayRefundPaidAt(ProfileGameModel model) =>
      switch (model.fairPlayRefundPaidAt) {
        final millis? => DateTime.fromMillisecondsSinceEpoch(millis),
        null => null,
      };
}

const _profileGameConverters = [
  TypeConverter<GameModelVariant, GameVariant>(decodeGameVariant),
  TypeConverter<GameModelSpeed, GameSpeedClass>(decodeGameSpeed),
  TypeConverter<GameModelSide, GameSide>(decodeGameSide),
  TypeConverter<ProfileGameModelConclusionReason, ProfileGameConclusionReason>(
    decodeProfileGameConclusionReason,
  ),
];

ProfileGameConclusionReason decodeProfileGameConclusionReason(
  ProfileGameModelConclusionReason wire,
) => switch (wire) {
  .CHECKMATE => .checkmate,
  .RESIGNATION => .resignation,
  .TIMEOUT => .timeout,
  .DISCONNECT => .disconnect,
  .AGREEMENT => .agreement,
  .STALEMATE => .stalemate,
  .FIFTY_MOVE => .fiftyMove,
  .INSUFFICIENT_MATERIAL => .insufficientMaterial,
  .ABORTED => .aborted,
  .NO_FIRST_MOVE => .noFirstMove,
  .TIMEOUT_INSUFFICIENT_MATERIAL => .timeoutInsufficientMaterial,
  .CAPTURE_LOST => .captureLost,
};

ProfileGame profileGameModelToEntity(ProfileGameModel source) =>
    ProfileGameMapper().convert<ProfileGameModel, ProfileGame>(source);

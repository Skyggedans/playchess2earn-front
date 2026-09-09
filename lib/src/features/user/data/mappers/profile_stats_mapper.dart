import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/user/data/models/profile_stats.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_stats.dart';

import 'profile_stats_mapper.auto_mappr.dart';

/// Wire → domain for the statistics panel.
///
/// The two shapes differ in exactly one way, deliberately: the wire carries
/// epoch millis and raw millisecond counts, the domain carries [DateTime] and
/// [Duration]. Converting at the boundary is what keeps "0 ms" and "no session
/// recorded" from looking alike above it.
@AutoMappr([
  MapType<ProfileStatsModel, ProfileStats>(),
  MapType<ProfileGamesModel, ProfileGamesBreakdown>(
    fields: [Field('timePlayed', custom: ProfileStatsMapper.timePlayed)],
  ),
  MapType<ProfileResultsModel, ProfileResults>(),
  MapType<ProfileExtremesModel, ProfileExtremes>(
    fields: [
      Field('highestRatingAt', custom: ProfileStatsMapper.highestRatingAt),
      Field('lowestRatingAt', custom: ProfileStatsMapper.lowestRatingAt),
      Field('longestSession', custom: ProfileStatsMapper.longestSession),
      Field('averageSession', custom: ProfileStatsMapper.averageSession),
    ],
  ),
  MapType<ProfileStatGameModel, ProfileStatGame>(
    fields: [Field('playedAt', custom: ProfileStatsMapper.playedAt)],
  ),
])
class ProfileStatsMapper extends $ProfileStatsMapper {
  static Duration timePlayed(ProfileGamesModel model) =>
      Duration(milliseconds: model.timePlayedMs);

  static DateTime? highestRatingAt(ProfileExtremesModel model) =>
      _at(model.highestRatingAt);

  static DateTime? lowestRatingAt(ProfileExtremesModel model) =>
      _at(model.lowestRatingAt);

  static Duration? longestSession(ProfileExtremesModel model) =>
      _span(model.longestSessionMs);

  static Duration? averageSession(ProfileExtremesModel model) =>
      _span(model.averageSessionMs);

  static DateTime playedAt(ProfileStatGameModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.playedAt);

  static DateTime? _at(int? millis) =>
      millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);

  static Duration? _span(int? millis) =>
      millis == null ? null : Duration(milliseconds: millis);
}

ProfileStats profileStatsModelToEntity(ProfileStatsModel source) =>
    ProfileStatsMapper().convert<ProfileStatsModel, ProfileStats>(source);

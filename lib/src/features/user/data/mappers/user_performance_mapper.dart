import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/user/data/models/user_performance.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_performance.dart';
import 'package:playchess2earn/src/features/user/domain/enums/performance_period.dart';

import 'user_performance_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<PerformanceBucketModel, PerformanceBucket>(
    fields: [Field('startAt', custom: UserPerformanceMapper.bucketStartAt)],
  ),
  MapType<UserPerformanceModel, UserPerformance>(
    fields: [
      Field('period', custom: UserPerformanceMapper.period),
      Field('windowStart', custom: UserPerformanceMapper.windowStart),
      Field('windowEnd', custom: UserPerformanceMapper.windowEnd),
    ],
  ),
])
class UserPerformanceMapper extends $UserPerformanceMapper {
  static DateTime bucketStartAt(PerformanceBucketModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.startAt);

  static DateTime windowStart(UserPerformanceModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.windowStart);

  static DateTime windowEnd(UserPerformanceModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.windowEnd);

  /// Falls back to the week rather than throwing on an unknown name: a server
  /// that grows a fourth period should not blank the panel on an old client.
  static PerformancePeriod period(UserPerformanceModel model) =>
      PerformancePeriod.values.firstWhere(
        (period) => period.query == model.period,
        orElse: () => .week,
      );
}

UserPerformance userPerformanceModelToEntity(UserPerformanceModel source) =>
    UserPerformanceMapper().convert<UserPerformanceModel, UserPerformance>(
      source,
    );

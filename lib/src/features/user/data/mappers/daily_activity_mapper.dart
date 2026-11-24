import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/user/data/models/daily_activity.dart';
import 'package:playchess2earn/src/features/user/domain/entities/daily_activity.dart';

import 'daily_activity_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<DailyActivityModel, DailyActivity>(
    fields: [Field('day', custom: DailyActivityMapper.day)],
  ),
])
class DailyActivityMapper extends $DailyActivityMapper {
  /// The server's day is a UTC calendar day, so it is read as UTC midnight —
  /// parsed bare it would be local midnight, a day early west of Greenwich.
  static DateTime day(DailyActivityModel model) =>
      DateTime.parse('${model.date}T00:00:00Z');
}

DailyActivity dailyActivityModelToEntity(DailyActivityModel source) =>
    DailyActivityMapper().convert<DailyActivityModel, DailyActivity>(source);

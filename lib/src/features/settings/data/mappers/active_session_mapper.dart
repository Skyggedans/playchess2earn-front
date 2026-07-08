import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/settings/data/models/active_session_model.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/active_session.dart';

import 'active_session_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ActiveSessionModel, ActiveSession>(
    fields: [Field('lastActiveAt', custom: ActiveSessionMapper.lastActiveAt)],
  ),
])
class ActiveSessionMapper extends $ActiveSessionMapper {
  static DateTime lastActiveAt(ActiveSessionModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.lastActiveAt);
}

ActiveSession activeSessionModelToEntity(ActiveSessionModel source) =>
    ActiveSessionMapper().convert<ActiveSessionModel, ActiveSession>(source);

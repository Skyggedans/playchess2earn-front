import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/game/data/models/head_to_head_model.dart';
import 'package:playchess2earn/src/features/game/domain/entities/head_to_head.dart';

import 'head_to_head_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<HeadToHeadRoundModel, HeadToHeadRound>(
    fields: [
      Field('playedAt', custom: HeadToHeadMapper.playedAt),
      Field('isAnnulled', from: 'annulled'),
    ],
  ),
  MapType<HeadToHeadModel, HeadToHead>(),
])
class HeadToHeadMapper extends $HeadToHeadMapper {
  /// Epoch millis on the wire: the server has no JSR-310 Jackson module, so a
  /// date leaves it as a number.
  static DateTime? playedAt(HeadToHeadRoundModel model) {
    final millis = model.playedAt;

    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }
}

HeadToHead headToHeadModelToHeadToHead(HeadToHeadModel source) =>
    HeadToHeadMapper().convert<HeadToHeadModel, HeadToHead>(source);

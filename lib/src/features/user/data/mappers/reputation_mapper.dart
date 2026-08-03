import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/user/data/models/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';

import 'reputation_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ReputationModel, Reputation>(),
  MapType<ReputationTrendPointModel, ReputationTrendPoint>(
    fields: [Field('at', custom: ReputationMapper.at)],
  ),
  MapType<ReputationEventModel, ReputationEvent>(
    fields: [Field('createdAt', custom: ReputationMapper.createdAt)],
  ),
], converters: _reputationConverters)
class ReputationMapper extends $ReputationMapper {
  static DateTime at(ReputationTrendPointModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.at);

  static DateTime createdAt(ReputationEventModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.createdAt);
}

const _reputationConverters = [
  TypeConverter<ReputationEventModelSource, ReputationSource>(
    decodeReputationSource,
  ),
  TypeConverter<ReputationModelBand, ReputationBand>(decodeReputationBand),
];

ReputationSource decodeReputationSource(ReputationEventModelSource wire) =>
    switch (wire) {
      .AUTO => .auto,
      .TRIBUNAL => .tribunal,
      .SYSTEM => .system,
    };

ReputationBand decodeReputationBand(ReputationModelBand wire) => switch (wire) {
  .EXCELLENT => .excellent,
  .GOOD => .good,
  .WARNING => .warning,
  .RESTRICTED => .restricted,
  .SUSPENDED => .suspended,
};

Reputation reputationModelToEntity(ReputationModel source) =>
    ReputationMapper().convert<ReputationModel, Reputation>(source);

ReputationEvent reputationEventModelToEntity(ReputationEventModel source) =>
    ReputationMapper().convert<ReputationEventModel, ReputationEvent>(source);

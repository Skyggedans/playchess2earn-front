import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/user/data/models/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';

import 'tribunal_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<TribunalCaseModel, TribunalCase>(
    fields: [Field('closesAt', custom: TribunalMapper.closesAt)],
  ),
  MapType<TribunalPanelistModel, TribunalPanelist>(),
  MapType<TribunalResolvedCaseModel, TribunalResolvedCase>(
    fields: [Field('resolvedAt', custom: TribunalMapper.resolvedAt)],
  ),
  MapType<EligibilityModel, TribunalEligibility>(),
  MapType<TribunalModeratorStatusModel, TribunalModeratorStatus>(),
], converters: _tribunalConverters)
class TribunalMapper extends $TribunalMapper {
  static DateTime closesAt(TribunalCaseModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.closesAt);

  static DateTime resolvedAt(TribunalResolvedCaseModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.resolvedAt);
}

const _tribunalConverters = [
  TypeConverter<TribunalCaseModelType, TribunalCaseType>(
    decodeTribunalCaseType,
  ),
  TypeConverter<TribunalResolvedCaseModelVerdict, Verdict>(decodeVerdict),
  TypeConverter<TribunalModelVoteChoice, VoteChoice>(decodeVoteChoice),
];

TribunalCaseType decodeTribunalCaseType(TribunalCaseModelType wire) =>
    switch (wire) {
      .CHAT_ABUSE => .chatAbuse,
      .SANDBAGGING => .sandbagging,
      .WIN_TRADING => .winTrading,
      .MULTI_ACCOUNTING => .multiAccounting,
      .ENGINE_ASSISTANCE => .engineAssistance,
    };

Verdict decodeVerdict(TribunalResolvedCaseModelVerdict wire) => switch (wire) {
  .GUILTY => .guilty,
  .NOT_GUILTY => .notGuilty,
};

VoteChoice decodeVoteChoice(TribunalModelVoteChoice wire) => switch (wire) {
  .GUILTY => .guilty,
  .NOT_GUILTY => .notGuilty,
  .ABSTAIN => .abstain,
};

/// Encode a domain vote for the cast-vote request body.
TribunalModelVoteChoice voteChoiceToModel(VoteChoice choice) =>
    switch (choice) {
      .guilty => .GUILTY,
      .notGuilty => .NOT_GUILTY,
      .abstain => .ABSTAIN,
    };

TribunalCase tribunalCaseModelToEntity(TribunalCaseModel source) =>
    TribunalMapper().convert<TribunalCaseModel, TribunalCase>(source);

TribunalResolvedCase tribunalResolvedCaseModelToEntity(
  TribunalResolvedCaseModel source,
) => TribunalMapper().convert<TribunalResolvedCaseModel, TribunalResolvedCase>(
  source,
);

TribunalModeratorStatus tribunalModeratorStatusModelToEntity(
  TribunalModeratorStatusModel source,
) => TribunalMapper()
    .convert<TribunalModeratorStatusModel, TribunalModeratorStatus>(source);

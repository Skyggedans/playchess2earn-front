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
  MapType<AppealStateModel, AppealState>(
    fields: [
      Field('appealDeadline', custom: TribunalMapper.appealDeadline),
      Field('appealFiledAt', custom: TribunalMapper.appealFiledAt),
      Field('appealClosesAt', custom: TribunalMapper.appealClosesAt),
      Field('overturnedAt', custom: TribunalMapper.overturnedAt),
    ],
  ),
], converters: _tribunalConverters)
class TribunalMapper extends $TribunalMapper {
  static DateTime closesAt(TribunalCaseModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.closesAt);

  static DateTime resolvedAt(TribunalResolvedCaseModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.resolvedAt);

  /// Null survives as null throughout: every appeal timestamp is absent until
  /// the step it belongs to has happened, and a missing one must not become
  /// the epoch.
  static DateTime? appealDeadline(AppealStateModel model) =>
      _epochOrNull(model.appealDeadline);

  static DateTime? appealFiledAt(AppealStateModel model) =>
      _epochOrNull(model.appealFiledAt);

  static DateTime? appealClosesAt(AppealStateModel model) =>
      _epochOrNull(model.appealClosesAt);

  static DateTime? overturnedAt(AppealStateModel model) =>
      _epochOrNull(model.overturnedAt);

  static DateTime? _epochOrNull(int? millis) =>
      millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
}

const _tribunalConverters = [
  TypeConverter<TribunalCaseModelType, TribunalCaseType>(
    decodeTribunalCaseType,
  ),
  TypeConverter<TribunalResolvedCaseModelVerdict, Verdict>(decodeVerdict),
  TypeConverter<TribunalModelVoteChoice, VoteChoice>(decodeVoteChoice),
  TypeConverter<TribunalCaseModelStatus, TribunalCaseStatus>(
    decodeTribunalCaseStatus,
  ),
  TypeConverter<AppealBlockReasonModel, AppealBlockReason>(
    decodeAppealBlockReason,
  ),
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

TribunalCaseStatus decodeTribunalCaseStatus(TribunalCaseModelStatus wire) =>
    switch (wire) {
      .OPEN => .open,
      .RESOLVED => .resolved,
      .ESCALATED => .escalated,
    };

AppealBlockReason decodeAppealBlockReason(AppealBlockReasonModel wire) =>
    switch (wire) {
      .NOT_THE_ACCUSED => .notTheAccused,
      .NOT_RESOLVED => .notResolved,
      .NOT_GUILTY_VERDICT => .notGuiltyVerdict,
      .WINDOW_CLOSED => .windowClosed,
      .ALREADY_APPEALED => .alreadyAppealed,
      .IS_AN_APPEAL => .isAnAppeal,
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

AppealState appealStateModelToEntity(AppealStateModel source) =>
    TribunalMapper().convert<AppealStateModel, AppealState>(source);

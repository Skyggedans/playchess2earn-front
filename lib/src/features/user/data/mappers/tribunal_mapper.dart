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
    fields: [
      Field('resolvedAt', custom: TribunalMapper.resolvedAt),
      Field('overturnedAt', custom: TribunalMapper.archiveOverturnedAt),
    ],
  ),
  MapType<TribunalCaseGameModel, TribunalCaseGame>(
    fields: [Field('playedAt', custom: TribunalMapper.casePlayedAt)],
  ),
  MapType<EligibilityModel, TribunalEligibility>(
    fields: [Field('meetsBaseline', custom: TribunalMapper.meetsBaseline)],
  ),
  MapType<TribunalModeratorStatusModel, TribunalModeratorStatus>(),
  MapType<ModeratorBondModel, ModeratorBond>(
    fields: [
      Field('postedAt', custom: TribunalMapper.bondPostedAt),
      Field('settledAt', custom: TribunalMapper.bondSettledAt),
    ],
  ),
  MapType<CalibrationStateModel, CalibrationState>(
    fields: [
      Field('submittedAt', custom: TribunalMapper.calibrationSubmittedAt),
      Field('retakeAvailableAt', custom: TribunalMapper.retakeAvailableAt),
      Field('liveExpiresAt', custom: TribunalMapper.liveExpiresAt),
    ],
  ),
  MapType<CalibrationQuestionModel, CalibrationQuestion>(),
  MapType<CalibrationSessionModel, CalibrationSession>(
    fields: [Field('expiresAt', custom: TribunalMapper.sessionExpiresAt)],
  ),
  MapType<CalibrationResultModel, CalibrationResult>(
    fields: [Field('retakeAvailableAt', custom: TribunalMapper.resultRetakeAt)],
  ),
  MapType<AppealStateModel, AppealState>(
    fields: [
      Field('appealDeadline', custom: TribunalMapper.appealDeadline),
      Field('appealFiledAt', custom: TribunalMapper.appealFiledAt),
      Field('appealClosesAt', custom: TribunalMapper.appealClosesAt),
      Field('overturnedAt', custom: TribunalMapper.overturnedAt),
      Field('clawedBack', custom: TribunalMapper.clawedBack),
      Field('clawbackReturnedAt', custom: TribunalMapper.clawbackReturnedAt),
    ],
  ),
], converters: _tribunalConverters)
class TribunalMapper extends $TribunalMapper {
  static DateTime closesAt(TribunalCaseModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.closesAt);

  static DateTime resolvedAt(TribunalResolvedCaseModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.resolvedAt);

  /// Null for every verdict that stands — which is nearly all of them.
  static DateTime? archiveOverturnedAt(TribunalResolvedCaseModel model) =>
      _epochOrNull(model.overturnedAt);

  static DateTime casePlayedAt(TribunalCaseGameModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.playedAt);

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

  static double? clawedBack(AppealStateModel model) => model.clawedBackAmount;

  static DateTime? clawbackReturnedAt(AppealStateModel model) =>
      _epochOrNull(model.clawbackReturnedAt);

  /// A server that predates the baseline/all split sends only `meetsAll`.
  /// Falling back to it keeps the call to action pressable — defaulting to
  /// false would deadlock the very button that starts the calibration.
  static bool meetsBaseline(EligibilityModel model) =>
      model.meetsBaseline ?? model.meetsAll;

  static DateTime? bondPostedAt(ModeratorBondModel model) =>
      _epochOrNull(model.postedAt);

  static DateTime? bondSettledAt(ModeratorBondModel model) =>
      _epochOrNull(model.settledAt);

  static DateTime? calibrationSubmittedAt(CalibrationStateModel model) =>
      _epochOrNull(model.submittedAt);

  static DateTime? retakeAvailableAt(CalibrationStateModel model) =>
      _epochOrNull(model.retakeAvailableAt);

  static DateTime? liveExpiresAt(CalibrationStateModel model) =>
      _epochOrNull(model.liveExpiresAt);

  static DateTime sessionExpiresAt(CalibrationSessionModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.expiresAt);

  static DateTime? resultRetakeAt(CalibrationResultModel model) =>
      _epochOrNull(model.retakeAvailableAt);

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
  TypeConverter<ModeratorBondModelState?, ModeratorBondState?>(
    decodeModeratorBondState,
  ),
];

/// A state this build has never heard of decodes to [ModeratorBondState.unknown]
/// rather than throwing: the rail renders it as "settled" and the money is not
/// the client's to decide about anyway.
ModeratorBondState? decodeModeratorBondState(ModeratorBondModelState? wire) =>
    switch (wire) {
      .HELD => .held,
      .RETURNED => .returned,
      .SLASHED => .slashed,
      null => null,
    };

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

ModeratorBond moderatorBondModelToEntity(ModeratorBondModel source) =>
    TribunalMapper().convert<ModeratorBondModel, ModeratorBond>(source);

CalibrationState calibrationStateModelToEntity(CalibrationStateModel source) =>
    TribunalMapper().convert<CalibrationStateModel, CalibrationState>(source);

CalibrationSession calibrationSessionModelToEntity(
  CalibrationSessionModel source,
) => TribunalMapper().convert<CalibrationSessionModel, CalibrationSession>(
  source,
);

CalibrationResult calibrationResultModelToEntity(
  CalibrationResultModel source,
) =>
    TribunalMapper().convert<CalibrationResultModel, CalibrationResult>(source);

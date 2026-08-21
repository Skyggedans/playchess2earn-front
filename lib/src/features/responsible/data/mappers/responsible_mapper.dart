import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/responsible/data/mappers/responsible_enum_converters.dart';
import 'package:playchess2earn/src/features/responsible/data/models/responsible.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';

import 'responsible_mapper.auto_mappr.dart';

/// Timestamps cross as epoch milliseconds, so every one of them needs a custom
/// field — the same shape `ActiveSessionMapper` and `UserMapper` use for the
/// session and the account lock.
@AutoMappr([
  MapType<ResponsiblePendingRaiseModel, ResponsiblePendingRaise>(
    fields: [Field('effectiveAt', custom: ResponsibleMapper.effectiveAt)],
  ),
  MapType<ResponsibleLimitModel, ResponsibleLimit>(
    fields: [
      Field('resetsAt', custom: ResponsibleMapper.resetsAt),
      Field('setAt', custom: ResponsibleMapper.setAt),
    ],
  ),
  MapType<ResponsibleBreakModel, ResponsibleBreak>(
    fields: [
      Field('startedAt', custom: ResponsibleMapper.startedAt),
      Field('endsAt', custom: ResponsibleMapper.endsAt),
      Field('reopenableFrom', custom: ResponsibleMapper.reopenableFrom),
      Field('reopenRequestedAt', custom: ResponsibleMapper.reopenRequestedAt),
      Field('reopenEffectiveAt', custom: ResponsibleMapper.reopenEffectiveAt),
    ],
  ),
  MapType<ResponsibleStatusModel, ResponsibleState>(
    fields: [Field('isLossLimitAdvisory', from: 'lossLimitsAdvisory')],
  ),
  MapType<ResponsibleSessionPulseModel, ResponsibleSessionPulse>(
    fields: [Field('since', custom: ResponsibleMapper.since)],
  ),
], converters: _responsibleConverters)
class ResponsibleMapper extends $ResponsibleMapper {
  const ResponsibleMapper();

  static DateTime effectiveAt(ResponsiblePendingRaiseModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.effectiveAt);

  static DateTime? resetsAt(ResponsibleLimitModel model) => _at(model.resetsAt);

  static DateTime? setAt(ResponsibleLimitModel model) => _at(model.setAt);

  static DateTime startedAt(ResponsibleBreakModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.startedAt);

  static DateTime? endsAt(ResponsibleBreakModel model) => _at(model.endsAt);

  static DateTime? reopenableFrom(ResponsibleBreakModel model) =>
      _at(model.reopenableFrom);

  static DateTime? reopenRequestedAt(ResponsibleBreakModel model) =>
      _at(model.reopenRequestedAt);

  static DateTime? reopenEffectiveAt(ResponsibleBreakModel model) =>
      _at(model.reopenEffectiveAt);

  static DateTime since(ResponsibleSessionPulseModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.sinceEpochMs);

  static DateTime? _at(int? epochMs) =>
      epochMs == null ? null : DateTime.fromMillisecondsSinceEpoch(epochMs);
}

const _responsibleConverters = [
  ...coreConverters,
  TypeConverter<ResponsibleModelLimitField, ResponsibleLimitField>(
    limitFieldFromModel,
  ),
  TypeConverter<ResponsibleModelBreakKind, ResponsibleBreakKind>(
    breakKindFromModel,
  ),
  TypeConverter<ResponsibleModelPayoutState, ResponsibleBreakPayoutState>(
    payoutStateFromModel,
  ),
];

/// The public entry points. Nothing outside this file builds a mapper.
ResponsibleState responsibleStatusModelToState(ResponsibleStatusModel source) =>
    const ResponsibleMapper().convert<ResponsibleStatusModel, ResponsibleState>(
      source,
    );

ResponsibleSessionPulse responsibleSessionPulseModelToEntity(
  ResponsibleSessionPulseModel source,
) => const ResponsibleMapper()
    .convert<ResponsibleSessionPulseModel, ResponsibleSessionPulse>(source);

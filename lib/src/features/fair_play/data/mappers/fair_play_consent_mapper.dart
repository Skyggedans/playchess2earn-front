import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/fair_play/data/models/fair_play_consent.dart';
import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';

import 'fair_play_consent_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<FairPlayGrantModel, FairPlayGrant>(
    fields: [Field('grantedAt', custom: FairPlayConsentMapper.grantedAt)],
  ),
  MapType<FairPlayConsentModel, FairPlayConsent>(),
])
class FairPlayConsentMapper extends $FairPlayConsentMapper {
  static DateTime grantedAt(FairPlayGrantModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.grantedAt);
}

FairPlayConsent fairPlayConsentModelToEntity(FairPlayConsentModel source) =>
    FairPlayConsentMapper().convert<FairPlayConsentModel, FairPlayConsent>(
      source,
    );

/// The scope as the server spells it — in a body and in a path alike.
FairPlayConsentModelScope encodeFairPlayConsentScope(
  FairPlayConsentScope scope,
) => switch (scope) {
  .proctoring => .PROCTORING,
  .arena => .ARENA,
};

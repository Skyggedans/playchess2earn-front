import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/user/data/models/referral.dart';
import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';

import 'referral_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ReferralSummaryModel, ReferralSummary>(),
  MapType<ReferralInviteModel, ReferralInvite>(
    fields: [Field('joinedAt', custom: ReferralMapper.joinedAt)],
  ),
  MapType<ReferralHistoryEntryModel, ReferralHistoryEntry>(
    fields: [Field('at', custom: ReferralMapper.at)],
  ),
  MapType<ReferralLeaderboardEntryModel, ReferralLeaderboardEntry>(),
  MapType<ReferralLeaderboardModel, ReferralLeaderboard>(),
  MapType<ReferralPreviewModel, ReferralPreview>(),
], converters: _referralConverters)
class ReferralMapper extends $ReferralMapper {
  static DateTime joinedAt(ReferralInviteModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.joinedAt);

  static DateTime at(ReferralHistoryEntryModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.at);
}

const _referralConverters = [
  TypeConverter<ReferralInviteModelStatus, ReferralStatus>(
    decodeReferralStatus,
  ),
  TypeConverter<ReferralHistoryEntryModelState, ReferralAccrualState>(
    decodeReferralAccrualState,
  ),
  TypeConverter<ReferralModelLeaderboardPrivacy, ReferralLeaderboardPrivacy>(
    decodeReferralLeaderboardPrivacy,
  ),
];

ReferralStatus decodeReferralStatus(ReferralInviteModelStatus wire) =>
    switch (wire) {
      .JOINED => .joined,
      .ACTIVE => .active,
    };

ReferralAccrualState decodeReferralAccrualState(
  ReferralHistoryEntryModelState wire,
) => switch (wire) {
  .PAID => .paid,
  .CLEARING => .clearing,
};

ReferralLeaderboardPrivacy decodeReferralLeaderboardPrivacy(
  ReferralModelLeaderboardPrivacy wire,
) => switch (wire) {
  .OPTED => .opted,
  .ANON => .anon,
  .HIDDEN => .hidden,
};

/// The reverse of [decodeReferralLeaderboardPrivacy] — the privacy toggle is
/// the one thing this feature sends back up the wire.
ReferralModelLeaderboardPrivacy encodeReferralLeaderboardPrivacy(
  ReferralLeaderboardPrivacy privacy,
) => switch (privacy) {
  .opted => .OPTED,
  .anon => .ANON,
  .hidden => .HIDDEN,
};

ReferralSummary referralSummaryModelToEntity(ReferralSummaryModel source) =>
    ReferralMapper().convert<ReferralSummaryModel, ReferralSummary>(source);

ReferralInvite referralInviteModelToEntity(ReferralInviteModel source) =>
    ReferralMapper().convert<ReferralInviteModel, ReferralInvite>(source);

ReferralHistoryEntry referralHistoryEntryModelToEntity(
  ReferralHistoryEntryModel source,
) => ReferralMapper().convert<ReferralHistoryEntryModel, ReferralHistoryEntry>(
  source,
);

ReferralLeaderboard referralLeaderboardModelToEntity(
  ReferralLeaderboardModel source,
) => ReferralMapper().convert<ReferralLeaderboardModel, ReferralLeaderboard>(
  source,
);

ReferralPreview referralPreviewModelToEntity(ReferralPreviewModel source) =>
    ReferralMapper().convert<ReferralPreviewModel, ReferralPreview>(source);

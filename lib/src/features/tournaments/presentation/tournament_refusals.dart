import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/features/tournaments/domain/enums/tournament_create_refusal.dart';

/// What to say when the server refused to create the tournament for a reason
/// it named — or null when the failure was something else and the caller's own
/// message is the right one.
///
/// A string rather than an exception type, as `responsibleRefusalText` is: the
/// one caller only needs the sentence, shown in the wizard's footer where the
/// organizer can still change what was refused.
String? tournamentCreateRefusalText(
  BuildContext context,
  Object error, {
  String? brandName,
}) {
  final refusal = TournamentCreateRefusal.fromCode(apiErrorCodeOf(error));

  if (refusal == null) return null;

  final t = context.t.tournaments.createRefused;

  return switch (refusal) {
    .sponsorNotAllowed => t.sponsorNotAllowed,
    .sponsorNoBillingMember => t.sponsorNoBillingMember,
    .sponsorCampaignNotLive => t.sponsorCampaignNotLive,
    .sponsorBoostBelowMin => t.sponsorBoostBelowMin,
    .sponsorBoostAboveMax => t.sponsorBoostAboveMax,
    .sponsorCampaignBudgetExceeded => t.sponsorCampaignBudgetExceeded,
    .sponsorInsufficientFunds => t.sponsorInsufficientFunds,
    .insufficientFunds => t.insufficientFunds,
    .dailyQuota => t.dailyQuota,
    .campaignChanged => t.campaignChanged,
    .youthCategory => t.youthCategory(
      brand: brandName ?? context.t.tournaments.createRefused.thisBrand,
    ),
    .youthMoneyMission => t.youthMoneyMission,
    .sponsorEventAfterTerm => t.sponsorEventAfterTerm,
  };
}

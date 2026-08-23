import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// Top-level so the converter list can stay `const`.
///
/// An unrecognised value degrades rather than throwing: the server growing a
/// category or a status must not blank a brand's whole page for a client that
/// has not shipped yet.
GameSpeedClass speedFromModel(SponsorModelSpeed source) => switch (source) {
  .BULLET => .bullet,
  .BLITZ => .blitz,
  .RAPID => .rapid,
  .CLASSICAL => .classical,
  // Nothing sensible to guess, and the row still has to draw. Blitz is the
  // commonest bucket by a wide margin, and the time control is printed beside
  // it anyway, so a wrong label here is visibly contradicted rather than
  // believed.
  .UNKNOWN => .blitz,
};

SponsorCategoryPolicy categoryPolicyFromModel(
  SponsorModelCategoryPolicy source,
) => switch (source) {
  .ALLOWED => .allowed,
  .RESTRICTED => .restricted,
  .BLOCKED => .blocked,
  .UNKNOWN => .unknown,
};

SponsorStatus statusFromModel(SponsorModelStatus source) => switch (source) {
  .DRAFT => .draft,
  .PENDING_REVIEW => .pendingReview,
  .VERIFIED => .verified,
  .RESTRICTED => .restricted,
  .REJECTED => .rejected,
  .CLOSED => .closed,
  .UNKNOWN => .unknown,
};

SponsorRole roleFromModel(SponsorModelRole source) => switch (source) {
  .OWNER => .owner,
  .MANAGER => .manager,
  .FINANCE => .finance,
  .ANALYST => .analyst,
  .UNKNOWN => .unknown,
};

SponsorCampaignStatus campaignStatusFromModel(
  SponsorModelCampaignStatus source,
) => switch (source) {
  .DRAFT => .draft,
  .LIVE => .live,
  .COMPLETED => .completed,
  .CANCELLED => .cancelled,
  .UNKNOWN => .unknown,
};

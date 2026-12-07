import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';

/// The server's upper-case enum words, both ways (EG-875). A word this build
/// has not heard of reads as `unknown` rather than throwing.
CreatorPlatform platformFromWire(String source) => switch (source) {
  'YOUTUBE' => .youtube,
  'TIKTOK' => .tiktok,
  'INSTAGRAM' => .instagram,
  'X' => .x,
  'TELEGRAM' => .telegram,
  'TWITCH' => .twitch,
  'OTHER' => .other,
  _ => .unknown,
};

String platformToWire(CreatorPlatform platform) => switch (platform) {
  .youtube => 'YOUTUBE',
  .tiktok => 'TIKTOK',
  .instagram => 'INSTAGRAM',
  .x => 'X',
  .telegram => 'TELEGRAM',
  .twitch => 'TWITCH',
  .other || .unknown => 'OTHER',
};

CreatorStatus creatorStatusFromWire(String source) => switch (source) {
  'PENDING' => .pending,
  'APPROVED' => .approved,
  'REJECTED' => .rejected,
  _ => .unknown,
};

KickstarterCampaignStatus campaignStatusFromWire(String source) =>
    switch (source) {
      'PRELAUNCH' => .prelaunch,
      'LIVE' => .live,
      'FUNDED' => .funded,
      'ENDED' => .ended,
      _ => .unknown,
    };

String campaignStatusToWire(KickstarterCampaignStatus status) =>
    switch (status) {
      .live => 'LIVE',
      .funded => 'FUNDED',
      .ended => 'ENDED',
      .prelaunch || .unknown => 'PRELAUNCH',
    };

CreatorPayoutStatus payoutStatusFromWire(String source) => switch (source) {
  'TO_PAY' => .toPay,
  'PAID' => .paid,
  _ => .unknown,
};

String payoutStatusToWire(CreatorPayoutStatus status) => switch (status) {
  .paid => 'PAID',
  .toPay || .unknown => 'TO_PAY',
};

CreatorActivityFlag flagFromWire(String source) => switch (source) {
  'HIGH_DROPPED_SHARE' => .highDroppedShare,
  'MOSTLY_MINIMUM_PLEDGES' => .mostlyMinimumPledges,
  'CLICKS_WITHOUT_CONVERSION' => .clicksWithoutConversion,
  _ => .unknown,
};

/// `2027-01-10` as a local calendar date.
DateTime dateFromWire(String source) => DateTime.parse(source);

String dateToWire(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

DateTime? epochToDateTimeOrNull(int? millis) => millis == null
    ? null
    : DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);

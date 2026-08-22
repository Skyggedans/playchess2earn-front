import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';

part 'sponsor.freezed.dart';

/// A brand, as its public page draws it.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorProfile with _$SponsorProfile {
  const factory SponsorProfile({
    required String slug,
    required String name,
    String? about,
    String? logoUrl,

    /// `#rrggbb`, or null when the brand has not chosen one.
    String? accent,

    /// Verified **by us**, by hand. There is no KYB provider behind this.
    required bool isVerified,

    /// The industry, already humanised — "Aviation · travel".
    required String categoryLabel,

    /// Dates from the first event the brand actually funded, not from the day
    /// it registered.
    DateTime? sponsorSince,
    required SponsorCompany company,
    SponsorPerk? perk,
    required SponsorStats stats,
    @Default(<SponsorEvent>[]) List<SponsorEvent> live,
    @Default(<SponsorEvent>[]) List<SponsorEvent> upcoming,
    @Default(<SponsorEvent>[]) List<SponsorEvent> past,
    @Default(0) int totalTournaments,

    /// The member who runs the brand's events. Null before anybody is billing.
    SponsorPerson? person,
  }) = _SponsorPage;

  const SponsorProfile._();

  /// Whether there is anything at all to show under "tournaments".
  bool get hasEvents =>
      live.isNotEmpty || upcoming.isNotEmpty || past.isNotEmpty;
}

/// The company facts card.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorCompany with _$SponsorCompany {
  const factory SponsorCompany({
    String? legalName,
    required String industry,
    String? headquarters,
    String? website,
    required bool isVerified,
  }) = _SponsorCompany;
}

/// The player perk.
///
/// There is no redemption count here and there will not be one: redemption
/// happens at the merchant and the platform cannot observe it. What gets
/// counted is copies of the code.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorPerk with _$SponsorPerk {
  const factory SponsorPerk({
    required String code,
    String? description,
    DateTime? validUntil,
  }) = _SponsorPerk;
}

/// The four headline numbers, every one of them exact.
///
/// No impressions and no click-through rate: nothing counts a render, so the
/// denominator for a rate does not exist. [playersReached] is what stands in
/// their place, and it is a count of real distinct entrants.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorStats with _$SponsorStats {
  const factory SponsorStats({
    /// Contribution that actually reached a winner — not what was promised.
    @Default(0) double addedToPrizePools,
    @Default(0) int tournamentsSponsored,
    @Default(0) int playersReached,
    @Default(0) double biggestPrizePool,
  }) = _SponsorStats;
}

/// One of the brand's events.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorEvent with _$SponsorEvent {
  const factory SponsorEvent({
    required String id,
    required String name,
    required String slug,
    required GameSpeedClass speed,
    required int timeBaseMs,
    required int timeIncrementMs,
    required DateTime startsAt,
    @Default(0) int players,
    @Default(0) double pool,
    @Default(0) double sponsorBoost,

    /// Set only once somebody has actually won it.
    String? winnerNickname,
  }) = _SponsorEvent;
}

/// The person behind the brand: whoever's balance carries its money.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorPerson with _$SponsorPerson {
  const factory SponsorPerson({
    required String nickname,
    String? avatarUrl,
    required String role,
  }) = _SponsorPerson;
}

/// One row of the public brand directory.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorListing with _$SponsorListing {
  const factory SponsorListing({
    required String slug,
    required String name,
    String? logoUrl,
    String? accent,
    required String categoryLabel,
  }) = _SponsorListing;
}

/// One partnership tier.
///
/// [isSelfServe] is what the page branches on. A tier whose features are not
/// built cannot offer a purchase, so it says "Talk to us" instead of "Start
/// now" — and the server decides which is which, so the two cannot disagree
/// the day a feature ships.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorPackage with _$SponsorPackage {
  const factory SponsorPackage({
    required String id,
    required String name,

    /// Null means "Custom" — priced in a conversation.
    double? fromUsd,

    /// "event", "month", or null when there is no unit to price by.
    String? per,
    @Default(false) bool isFeatured,
    @Default(false) bool isSelfServe,
    @Default(<String>[]) List<String> features,
  }) = _SponsorPackage;
}

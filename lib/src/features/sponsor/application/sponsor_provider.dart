import 'dart:math';

import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/players/integration/players_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/sponsor/application/mission_claims_merge.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_beacon.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/datasources/mission_realtime_datasource.dart';
import 'package:playchess2earn/src/features/sponsor/data/datasources/mission_topics.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_mapper.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/add_brand_member_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/answer_quiz_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/attach_campaign_events_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/cancel_campaign_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/change_brand_member_role_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/claim_mission_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/create_campaign_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/detach_campaign_event_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_available_events_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_brand_budget_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_brand_campaign_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_brand_campaigns_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_brand_consents_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_brand_dashboard_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_brand_quiz_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_brand_statement_csv_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_brand_statement_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_brand_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_consent_offer_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_media_consent_offers_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_mission_payout_summary_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_my_brands_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_my_consents_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_quiz_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_sponsor_directory_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_sponsor_packages_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_sponsor_page_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_sponsor_placements_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/grant_consent_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/grant_media_consent_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/launch_campaign_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/record_sponsor_beacons_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/record_sponsor_page_open_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/record_sponsor_perk_copy_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/register_brand_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/remove_brand_member_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/save_quiz_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/set_billing_member_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/submit_brand_for_review_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/submit_quiz_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/update_brand_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/update_campaign_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/upload_brand_logo_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/withdraw_consent_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sponsor_provider.g.dart';

/// Two clients, one repository.
///
/// The public read side goes through the plain `dio` — a brand page has to
/// render for a signed-out visitor — while everything a brand's own team does
/// goes through the authorized one.
@riverpod
SponsorRepository sponsorRepository(Ref ref) => SponsorRepositoryImpl(
  api: SponsorApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
  brandApi: BrandApi(
    ref.read(authorizedDioProvider),
    baseUrl: AppConfig.baseurl,
  ),
  // Authorized too: a mission pays a named person, so there is nothing here a
  // signed-out visitor could be shown.
  missionApi: MissionApi(
    ref.read(authorizedDioProvider),
    baseUrl: AppConfig.baseurl,
  ),
);

@riverpod
GetSponsorPageUseCase getSponsorPageUseCase(Ref ref) =>
    GetSponsorPageUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
RecordSponsorPageOpenUseCase recordSponsorPageOpenUseCase(Ref ref) =>
    RecordSponsorPageOpenUseCase(
      repository: ref.read(sponsorRepositoryProvider),
    );

@riverpod
RecordSponsorPerkCopyUseCase recordSponsorPerkCopyUseCase(Ref ref) =>
    RecordSponsorPerkCopyUseCase(
      repository: ref.read(sponsorRepositoryProvider),
    );

@riverpod
RecordSponsorBeaconsUseCase recordSponsorBeaconsUseCase(Ref ref) =>
    RecordSponsorBeaconsUseCase(
      repository: ref.watch(sponsorRepositoryProvider),
    );

/// The one sponsor beacon of the app (EG-785).
///
/// Kept alive: it holds the repeat filter and the queued batch, and both have
/// to outlive the placement that reported into them. The use case is read at
/// send time rather than watched, so the beacon does not hold it alive between
/// batches.
@Riverpod(keepAlive: true)
SponsorBeacon sponsorBeacon(Ref ref) {
  final beacon = SponsorBeacon(
    send: (events) => ref.read(recordSponsorBeaconsUseCaseProvider)(events),
  );

  ref.onDispose(beacon.dispose);

  return beacon;
}

@riverpod
GetSponsorDirectoryUseCase getSponsorDirectoryUseCase(Ref ref) =>
    GetSponsorDirectoryUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetSponsorPackagesUseCase getSponsorPackagesUseCase(Ref ref) =>
    GetSponsorPackagesUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetSponsorPlacementsUseCase getSponsorPlacementsUseCase(Ref ref) =>
    GetSponsorPlacementsUseCase(
      repository: ref.read(sponsorRepositoryProvider),
    );

/// One brand's public page.
@riverpod
Future<SponsorProfile> sponsorPage(Ref ref, String slug) =>
    ref.read(getSponsorPageUseCaseProvider)(slug);

/// The public brand directory.
@riverpod
Future<List<SponsorListing>> sponsorDirectory(Ref ref) =>
    ref.read(getSponsorDirectoryUseCaseProvider)();

/// The partnership tiers.
///
/// Server-driven rather than hardcoded here: the server has to price a purchase
/// anyway, and — more to the point — it is the server that decides which tier
/// is self-serve. A client-side list of "which tier is real" would disagree
/// with it the day a feature ships.
@riverpod
Future<List<SponsorPackage>> sponsorPackages(Ref ref) =>
    ref.read(getSponsorPackagesUseCaseProvider)();

/// What the cheapest self-serve tier costs — the "from ◎N per event" a brand
/// page quotes. Null when no tier is self-serve.
///
/// Read off [sponsorPackages] rather than written into the page, which is how
/// the hero and the call to action came to quote two hard-coded 500s.
@riverpod
Future<double?> sponsorEntryPrice(Ref ref) async {
  final packages = await ref.watch(sponsorPackagesProvider.future);
  final prices = packages
      .where((package) => package.isSelfServe)
      .map((package) => package.fromUsd)
      .nonNulls;

  return prices.isEmpty ? null : prices.reduce(min);
}

/// Where a brand shows up, and which of it is built.
///
/// Server-driven for the same reason the tiers are: it is the server that
/// knows what shipped, and a client-side list of "which placement is real"
/// would disagree with it the day a feature lands.
@riverpod
Future<List<SponsorPlacement>> sponsorPlacements(Ref ref) =>
    ref.read(getSponsorPlacementsUseCaseProvider)();

@riverpod
GetMissionPayoutSummaryUseCase getMissionPayoutSummaryUseCase(Ref ref) =>
    GetMissionPayoutSummaryUseCase(
      repository: ref.read(sponsorRepositoryProvider),
    );

/// What the missions of one event have paid, for the line in the sponsor's
/// card on its tournament page.
@riverpod
Future<MissionPayoutSummary> missionPayoutSummary(
  Ref ref,
  String tournamentId,
) => ref.read(getMissionPayoutSummaryUseCaseProvider)(tournamentId);

@riverpod
GetMyBrandsUseCase getMyBrandsUseCase(Ref ref) =>
    GetMyBrandsUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetBrandUseCase getBrandUseCase(Ref ref) =>
    GetBrandUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetBrandCampaignsUseCase getBrandCampaignsUseCase(Ref ref) =>
    GetBrandCampaignsUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetBrandCampaignUseCase getBrandCampaignUseCase(Ref ref) =>
    GetBrandCampaignUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
CreateCampaignUseCase createCampaignUseCase(Ref ref) =>
    CreateCampaignUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
UpdateCampaignUseCase updateCampaignUseCase(Ref ref) =>
    UpdateCampaignUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
LaunchCampaignUseCase launchCampaignUseCase(Ref ref) =>
    LaunchCampaignUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
CancelCampaignUseCase cancelCampaignUseCase(Ref ref) =>
    CancelCampaignUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetBrandDashboardUseCase getBrandDashboardUseCase(Ref ref) =>
    GetBrandDashboardUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetBrandBudgetUseCase getBrandBudgetUseCase(Ref ref) =>
    GetBrandBudgetUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetBrandStatementUseCase getBrandStatementUseCase(Ref ref) =>
    GetBrandStatementUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetBrandStatementCsvUseCase getBrandStatementCsvUseCase(Ref ref) =>
    GetBrandStatementCsvUseCase(
      repository: ref.read(sponsorRepositoryProvider),
    );

@riverpod
RegisterBrandUseCase registerBrandUseCase(Ref ref) =>
    RegisterBrandUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
UpdateBrandUseCase updateBrandUseCase(Ref ref) =>
    UpdateBrandUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
SubmitBrandForReviewUseCase submitBrandForReviewUseCase(Ref ref) =>
    SubmitBrandForReviewUseCase(
      repository: ref.read(sponsorRepositoryProvider),
    );

@riverpod
UploadBrandLogoUseCase uploadBrandLogoUseCase(Ref ref) =>
    UploadBrandLogoUseCase(repository: ref.read(sponsorRepositoryProvider));

/// Brands the viewer acts for.
///
/// `keepAlive` because the tournament wizard reads it to draw its brand picker,
/// and a picker that refetches every time the step is revisited would blink.
/// Signed out it is simply empty — the call 401s and the notifier reports no
/// brands rather than an error, because "you have none" and "you are not signed
/// in" lead to the same screen.
@Riverpod(keepAlive: true)
Future<List<BrandSummary>> myBrands(Ref ref) async {
  final user = await ref.watch(currentUserProvider.future);

  if (user == null) return const [];

  return ref.read(getMyBrandsUseCaseProvider)();
}

@riverpod
AddBrandMemberUseCase addBrandMemberUseCase(Ref ref) =>
    AddBrandMemberUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
ChangeBrandMemberRoleUseCase changeBrandMemberRoleUseCase(Ref ref) =>
    ChangeBrandMemberRoleUseCase(
      repository: ref.read(sponsorRepositoryProvider),
    );

@riverpod
RemoveBrandMemberUseCase removeBrandMemberUseCase(Ref ref) =>
    RemoveBrandMemberUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
SetBillingMemberUseCase setBillingMemberUseCase(Ref ref) =>
    SetBillingMemberUseCase(repository: ref.read(sponsorRepositoryProvider));

/// One brand's private profile.
///
/// A notifier rather than a plain read so the team controller can put the brand
/// a team change answered with straight into it: those writes already return
/// the whole brand, and reading it again would only show the old team for the
/// length of a request.
@riverpod
class BrandNotifier extends _$BrandNotifier {
  @override
  Future<Brand> build(String slug) => ref.read(getBrandUseCaseProvider)(slug);

  /// Replaces the brand with one the server just answered with.
  void replace(Brand brand) => state = AsyncData(brand);
}

/// The players offered while an owner types the nickname of a new member.
@riverpod
Future<List<PlayerSuggestion>> memberSuggestions(Ref ref, String query) =>
    searchPlayerNicknames(ref, query);

/// What a brand's money is doing.
@riverpod
Future<BrandBudget> brandBudget(Ref ref, String slug) =>
    ref.read(getBrandBudgetUseCaseProvider)(slug);

/// What the brand actually reached.
///
/// The private endpoint, not the public page's stats: it answers for a brand
/// that is still in review as well as one that is live, and it counts things
/// the public page has no business knowing — page opens, code copies, cost per
/// player.
@riverpod
Future<BrandDashboard> brandDashboard(Ref ref, String slug) =>
    ref.read(getBrandDashboardUseCaseProvider)(slug);

/// The brand's campaigns, newest first.
///
/// `keepAlive` for the same reason [myBrands] is: the launch pre-flight reads
/// it to draw its picker, and a picker that refetches every time the page is
/// revisited would blink.
@Riverpod(keepAlive: true)
Future<List<SponsorCampaign>> brandCampaigns(Ref ref, String slug) =>
    ref.read(getBrandCampaignsUseCaseProvider)(slug);

/// The catalog a brand may buy from.
///
/// `keepAlive`: it is a config-shaped list that does not change while somebody
/// is composing a campaign, and refetching it per dialog would blink.
@Riverpod(keepAlive: true)
Future<List<MissionTemplateOption>> missionTemplates(Ref ref) =>
    ref.read(sponsorRepositoryProvider).missionTemplates();

/// The catalog on the public showcase.
///
/// Not [missionTemplates]: that one goes through the signed-in client and
/// answers 401 to a visitor, who is exactly who the showcase is for.
@riverpod
Future<List<MissionTemplateOption>> missionCatalog(Ref ref) =>
    ref.read(sponsorRepositoryProvider).missionCatalog();

/// The missions inside one campaign.
@riverpod
Future<List<SponsorMission>> campaignMissions(
  Ref ref,
  String slug,
  int campaignId,
) => ref.read(sponsorRepositoryProvider).missions(slug, campaignId);

/// What the viewer can see and collect right now.
///
/// Signed out it is simply empty — no call is made, because "you have none"
/// and "you are not signed in" lead to the same card. A signed-in read that
/// fails is an error, which the card shows with a Retry.
///
/// Kept current by the player's own missions topic: a mission moving, a reward
/// becoming collectable, a payout, the fund draining. Before it, a card showed
/// the numbers of page open and a Claim could be a 409 by the time it was
/// pressed.
///
/// The class name is load-bearing. `riverpod_generator` strips a `Notifier`
/// suffix, so this generates `myMissionClaimsProvider` and every reader and
/// every `ref.invalidate` keeps working.
@riverpod
class MyMissionClaimsNotifier extends _$MyMissionClaimsNotifier {
  @override
  Future<List<MissionClaim>> build() async {
    final user = await ref.watch(currentUserProvider.future);

    if (user == null) return const [];

    // Registered before the REST await, so a push that lands inside the round
    // trip is neither dropped nor attached to a `ref` that is already gone.
    // Held back until the read returns, then folded in on top of it.
    final held = <MissionPush>[];
    var isSeeded = false;

    ref.onDispose(held.clear);

    ref.listen(missionPushesProvider(user.id), (previous, next) {
      // Only a frame that is new. While the stream rebuilds (a token refresh
      // rebuilds the socket client) or errors, `value` is still the last frame,
      // and applying it again would put a collected row back to collectable.
      if (next.isLoading || next.hasError) return;

      final push = next.value;

      if (push == null || identical(push, previous?.value)) return;

      final current = state.value;

      if (!isSeeded || current == null) {
        held.add(push);

        return;
      }

      state = AsyncData(mergeMissionPush(current, push));
    });

    final List<MissionClaim> claims;

    try {
      claims = await ref.read(sponsorRepositoryProvider).myClaims();
    } catch (_) {
      // The Retry reads again and starts from a clean slate; what was held
      // would be older than that read.
      held.clear();

      rethrow;
    }

    isSeeded = true;

    return held.fold<List<MissionClaim>>(claims, mergeMissionPush);
  }

  /// A claim the player just collected, shown as paid without a second read.
  /// The push that follows says the same and changes nothing.
  void collected(MissionClaim claim) {
    final current = state.value;

    if (current == null) return;

    state = AsyncData(
      mergeMissionPush(
        current,
        MissionPush(kind: .paid, missionId: claim.missionId, claim: claim),
      ),
    );
  }
}

/// The player's own missions channel.
@riverpod
MissionRealtimeDataSource missionRealtime(Ref ref, int userId) =>
    MissionRealtimeDataSource(
      ref.watch(authorizedStompChannelProvider(MissionTopics.user(userId))),
    );

/// What happens to the player's missions, as it happens. A kind this build
/// predates is dropped here, before anything can act on it.
@riverpod
Stream<MissionPush> missionPushes(Ref ref, int userId) => ref
    .watch(missionRealtimeProvider(userId))
    .watch()
    .map(missionPushModelToEntity)
    .where((push) => push.kind != .unknown);

@riverpod
ClaimMissionUseCase claimMissionUseCase(Ref ref) =>
    ClaimMissionUseCase(repository: ref.watch(sponsorRepositoryProvider));

@riverpod
GetAvailableEventsUseCase getAvailableEventsUseCase(Ref ref) =>
    GetAvailableEventsUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
AttachCampaignEventsUseCase attachCampaignEventsUseCase(Ref ref) =>
    AttachCampaignEventsUseCase(
      repository: ref.read(sponsorRepositoryProvider),
    );

@riverpod
DetachCampaignEventUseCase detachCampaignEventUseCase(Ref ref) =>
    DetachCampaignEventUseCase(repository: ref.read(sponsorRepositoryProvider));

/// The brand's upcoming events a campaign could take.
@riverpod
Future<List<SponsorAvailableEvent>> availableEvents(
  Ref ref,
  String slug,
  int campaignId,
) => ref.read(getAvailableEventsUseCaseProvider)(slug, campaignId);

/// One campaign, with the events it paid for.
///
/// A notifier so that putting events in and taking them out can adopt the
/// campaign the server answered with: both answer the whole detail, checks
/// included, and reading it again would show the old events for a request.
@riverpod
class BrandCampaignNotifier extends _$BrandCampaignNotifier {
  @override
  Future<SponsorCampaign> build(String slug, int campaignId) =>
      ref.read(getBrandCampaignUseCaseProvider)(slug, campaignId);

  /// Puts events into the campaign. A refusal is thrown to the caller and
  /// leaves the state as it was.
  Future<void> attach(List<String> tournamentIds) async {
    final campaign = await ref.read(attachCampaignEventsUseCaseProvider)(
      slug,
      campaignId,
      tournamentIds,
    );

    _adopt(campaign);
  }

  /// Takes one event out of the (draft) campaign.
  Future<void> detach(String tournamentId) async {
    final campaign = await ref.read(detachCampaignEventUseCaseProvider)(
      slug,
      campaignId,
      tournamentId,
    );

    _adopt(campaign);
  }

  void _adopt(SponsorCampaign campaign) {
    state = AsyncData(campaign);

    // The cabinet's list counts events too; its next look must be a read.
    ref.invalidate(brandCampaignsProvider(slug));
  }
}

@riverpod
GetBrandQuizUseCase getBrandQuizUseCase(Ref ref) =>
    GetBrandQuizUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
SaveQuizUseCase saveQuizUseCase(Ref ref) =>
    SaveQuizUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
SubmitQuizUseCase submitQuizUseCase(Ref ref) =>
    SubmitQuizUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetQuizUseCase getQuizUseCase(Ref ref) =>
    GetQuizUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
AnswerQuizUseCase answerQuizUseCase(Ref ref) =>
    AnswerQuizUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetConsentOfferUseCase getConsentOfferUseCase(Ref ref) =>
    GetConsentOfferUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GrantConsentUseCase grantConsentUseCase(Ref ref) =>
    GrantConsentUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetMyConsentsUseCase getMyConsentsUseCase(Ref ref) =>
    GetMyConsentsUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
WithdrawConsentUseCase withdrawConsentUseCase(Ref ref) =>
    WithdrawConsentUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetMediaConsentOffersUseCase getMediaConsentOffersUseCase(Ref ref) =>
    GetMediaConsentOffersUseCase(
      repository: ref.read(sponsorRepositoryProvider),
    );

@riverpod
GrantMediaConsentUseCase grantMediaConsentUseCase(Ref ref) =>
    GrantMediaConsentUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetBrandConsentsUseCase getBrandConsentsUseCase(Ref ref) =>
    GetBrandConsentsUseCase(repository: ref.read(sponsorRepositoryProvider));

/// The quiz behind one mission, as the brand that wrote it sees it.
@riverpod
Future<SponsorQuiz> brandQuiz(Ref ref, String slug, int missionId) =>
    ref.read(getBrandQuizUseCaseProvider)(slug, missionId);

/// The quiz as this player is served it, with no answers in it.
@riverpod
Future<QuizAttempt> missionQuiz(Ref ref, int missionId) =>
    ref.read(getQuizUseCaseProvider)(missionId);

/// What a brand is asking this player to agree to.
@riverpod
Future<ConsentOffer> consentOffer(Ref ref, int missionId) =>
    ref.read(getConsentOfferUseCaseProvider)(missionId);

/// What this player has agreed to, withdrawn or not.
///
/// Signed out it is simply empty, for the same reason [myMissionClaims] is:
/// "you have none" and "you are not signed in" render the same.
@riverpod
Future<List<SponsorConsent>> myConsents(Ref ref) async {
  final user = await ref.watch(currentUserProvider.future);

  if (user == null) return const [];

  return ref.read(getMyConsentsUseCaseProvider)();
}

/// What the brand behind one settled event asks this winner.
///
/// Empty for anybody who holds no paid place there, and signed out: the server
/// answers `[]` rather than a refusal so a player who did not win learns
/// nothing about who did.
@riverpod
Future<List<MediaConsentOffer>> mediaConsentOffers(
  Ref ref,
  String tournamentId,
) async {
  final user = await ref.watch(currentUserProvider.future);

  if (user == null) return const [];

  return ref.read(getMediaConsentOffersUseCaseProvider)(tournamentId);
}

/// Who currently agrees to be named by one brand.
@riverpod
Future<List<SponsorConsent>> brandConsents(Ref ref, String slug) =>
    ref.read(getBrandConsentsUseCaseProvider)(slug);

import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

abstract interface class SponsorRepository {
  /// The public brand page at [slug].
  Future<SponsorProfile> page(String slug);

  /// Counts one open of [slug]'s page. The server keeps one per device a day.
  Future<void> recordPageOpen(String slug);

  /// Counts one copy of [slug]'s promo code — never a redemption, which
  /// happens at the merchant.
  Future<void> recordPerkCopy(String slug);

  /// Sends one batch of impressions and clicks. The server drops a viewer's
  /// repeats inside its own window too, so a resend counts nothing twice.
  Future<void> recordBeacons(List<SponsorBeaconEvent> events);

  /// The public brand directory.
  Future<List<SponsorListing>> directory({int page});

  /// The partnership tiers, priced by the server.
  Future<List<SponsorPackage>> packages();

  /// Where a brand shows up, with the server's word on which of it is live, in
  /// the server's order.
  Future<List<SponsorPlacement>> placements();

  /// What the missions of [tournamentId] have paid so far, for anyone to read.
  Future<MissionPayoutSummary> missionPayoutSummary(String tournamentId);

  /// Brands the viewer acts for. Empty is the ordinary case, not an error.
  Future<List<BrandSummary>> myBrands();

  Future<Brand> brand(String slug);

  Future<Brand> register({
    required String name,
    required String category,
    String? legalName,
    String? about,
    String? website,
    String? headquarters,
  });

  Future<Brand> update(String slug, BrandEdit edit);

  /// Hands the brand to a reviewer.
  Future<Brand> submitForReview(String slug);

  /// Adds the player with this nickname to the team. Every team change answers
  /// with the whole brand.
  Future<Brand> addMember(String slug, String nickname, SponsorRole role);

  Future<Brand> changeMemberRole(String slug, int userId, SponsorRole role);

  Future<Brand> removeMember(String slug, int userId);

  /// Makes this member the one whose balance carries the brand's escrow.
  Future<Brand> setBillingMember(String slug, int userId);

  Future<BrandBudget> budget(String slug);

  Future<BrandDashboard> dashboard(String slug);

  Future<List<SponsorCampaign>> campaigns(String slug);

  Future<SponsorCampaign> campaign(String slug, int campaignId);

  Future<SponsorCampaign> createCampaign(
    String slug, {
    required String name,
    required double prizeBoostBudget,
    double missionBudget,
    String? packageId,
  });

  Future<SponsorCampaign> updateCampaign(
    String slug,
    int campaignId, {
    required String name,
    required double prizeBoostBudget,
    double missionBudget,
  });

  Future<SponsorCampaign> launchCampaign(String slug, int campaignId);

  Future<SponsorCampaign> cancelCampaign(String slug, int campaignId);

  /// The brand's own upcoming events that are in no campaign, soonest first,
  /// each marked with why [campaignId] cannot take it, if it cannot.
  Future<List<SponsorAvailableEvent>> availableEvents(
    String slug,
    int campaignId,
  );

  /// Puts events into the campaign, all or none. Answers the whole campaign.
  Future<SponsorCampaign> attachEvents(
    String slug,
    int campaignId,
    List<String> tournamentIds,
  );

  /// Takes one event out of a draft campaign. Answers the whole campaign.
  Future<SponsorCampaign> detachEvent(
    String slug,
    int campaignId,
    String tournamentId,
  );

  // ---- missions --------------------------------------------------------

  Future<List<MissionTemplateOption>> missionTemplates();

  /// The same templates through the public door, for a visitor who is not
  /// signed in.
  Future<List<MissionTemplateOption>> missionCatalog();

  Future<List<SponsorMission>> missions(String slug, int campaignId);

  Future<SponsorMission> createMission(
    String slug,
    int campaignId, {
    required MissionTemplateKind template,
    String? tournamentId,
    required double rewardAmount,
    required double totalBudget,
    int threshold,
    int capPerPlayer,
    int? capPerDay,
    bool requiresJoinedEvent,

    /// The brand's own codes, for a mission that pays one. The pool is the
    /// mission's ceiling — nothing here invents a code, because an invented one
    /// means nothing at the brand's till.
    List<String> promoCodes,
  });

  Future<void> deleteMission(String slug, int campaignId, int missionId);

  /// What this player can see and collect right now.
  Future<List<MissionClaim>> myClaims();

  Future<MissionClaim> claimMission(int claimId);

  /// The quiz behind one mission, as the brand that wrote it sees it.
  Future<SponsorQuiz> brandQuiz(String slug, int missionId);

  Future<SponsorQuiz> saveQuiz(String slug, int missionId, QuizDraft draft);

  Future<SponsorQuiz> submitQuiz(String slug, int missionId);

  /// The quiz as this player is served it, with no answers in it.
  Future<QuizAttempt> quiz(int missionId);

  Future<QuizResult> answerQuiz(int missionId, List<int> answers);

  /// What a brand is asking for, in the words this player would agree to.
  Future<ConsentOffer> consentOffer(int missionId);

  Future<SponsorConsent> grantConsent(int missionId);

  /// Everything this player has agreed to, withdrawn or not.
  Future<List<SponsorConsent>> myConsents();

  Future<SponsorConsent> withdrawConsent(int consentId);

  /// What the brand behind a settled event asks this winner, one per purpose.
  /// Empty unless the caller holds a paid place there.
  Future<List<MediaConsentOffer>> mediaConsentOffers(String tournamentId);

  Future<SponsorConsent> grantMediaConsent(
    int campaignId,
    SponsorConsentPurpose purpose,
  );

  /// Who currently agrees to be named by the brand. Withdrawn rows are gone.
  Future<List<SponsorConsent>> brandConsents(String slug);

  /// [contentType] must be sniffed from [bytes], not guessed from the name:
  /// the server checks the declared type against the first bytes.
  Future<Brand> uploadLogo(
    String slug,
    List<int> bytes, {
    required String filename,
    required String contentType,
  });

  /// One page of the brand's money statement, newest first. [campaignId]
  /// narrows it to one campaign and the events attached to it, and [after] is
  /// the previous page's `nextCursor` — left null for the first page.
  Future<SponsorStatementPage> statement(
    String slug, {
    int? campaignId,
    String? after,
  });

  /// The same statement as the server's CSV, and whether it stopped short.
  Future<BrandStatementCsv> statementCsv(String slug, {int? campaignId});
}

/// A quiz on its way to the server.
///
/// Its own shape rather than the entity's: what a brand is editing has no
/// status, no review note and no code pool — those are the server's answers,
/// and a form that carried them could try to set them.
class QuizDraft {
  const QuizDraft({
    required this.title,
    required this.passScore,
    required this.questions,
  });

  final String title;
  final int passScore;
  final List<SponsorQuizQuestion> questions;
}

/// What an edit form carries.
///
/// A null field means the form did not show it, never "clear it" — the server
/// reads it the same way, and a partial edit must not wipe what it did not
/// carry.
class BrandEdit {
  const BrandEdit({
    this.name,
    this.legalName,
    this.about,
    this.category,
    this.website,
    this.headquarters,
    this.accent,
    this.perkCode,
    this.perkDescription,
    this.perkValidUntil,
  });

  final String? name;
  final String? legalName;
  final String? about;
  final String? category;
  final String? website;
  final String? headquarters;
  final String? accent;
  final String? perkCode;
  final String? perkDescription;
  final DateTime? perkValidUntil;
}

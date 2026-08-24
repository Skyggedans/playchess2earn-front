import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

abstract interface class SponsorRepository {
  /// The public brand page at [slug].
  Future<SponsorProfile> page(String slug);

  /// The public brand directory.
  Future<List<SponsorListing>> directory({int page});

  /// The partnership tiers, priced by the server.
  Future<List<SponsorPackage>> packages();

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

  Future<BrandBudget> budget(String slug);

  Future<BrandDashboard> dashboard(String slug);

  Future<List<SponsorCampaign>> campaigns(String slug);

  Future<SponsorCampaign> campaign(String slug, int campaignId);

  Future<SponsorCampaign> createCampaign(
    String slug, {
    required String name,
    required double prizeBoostBudget,
    double missionBudget,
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

  // ---- missions --------------------------------------------------------

  Future<List<MissionTemplateOption>> missionTemplates();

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
  });

  Future<void> deleteMission(String slug, int campaignId, int missionId);

  /// What this player can see and collect right now.
  Future<List<MissionClaim>> myClaims();

  Future<MissionClaim> claimMission(int claimId);

  Future<Brand> uploadLogo(String slug, List<int> bytes);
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

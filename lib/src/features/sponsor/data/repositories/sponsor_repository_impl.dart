import 'package:http_parser/http_parser.dart';
import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_enum_converters.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_mapper.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Two APIs behind one repository: the public read side and the brand's own.
///
/// They are separate clients because they sit on different sides of the auth
/// line — one goes through the plain `dio` so a signed-out visitor can read a
/// brand page, the other through the authorized one. Missions are a third,
/// because they are not the brand's workspace at all — they are a person
/// collecting what they earned.
class SponsorRepositoryImpl implements SponsorRepository {
  const SponsorRepositoryImpl({
    required this._api,
    required this._brandApi,
    required this._missionApi,
  });

  final SponsorApi _api;
  final BrandApi _brandApi;
  final MissionApi _missionApi;

  @override
  Future<SponsorProfile> page(String slug) async =>
      sponsorProfileModelToEntity(await _api.page(slug: slug));

  @override
  Future<void> recordPageOpen(String slug) => _api.recordPageOpen(slug: slug);

  @override
  Future<void> recordPerkCopy(String slug) => _api.recordPerkCopy(slug: slug);

  @override
  Future<void> recordBeacons(List<SponsorBeaconEvent> events) =>
      _api.recordBeacons(
        request: SponsorBeaconRequest(
          events: events
              .map(
                (event) => SponsorBeaconEventRequest(
                  brand: event.brand,
                  placement: event.placement.name,
                  kind: event.kind.name,
                ),
              )
              .toList(),
        ),
      );

  @override
  Future<List<SponsorListing>> directory({int page = 0}) async =>
      (await _api.directory(
        page: page,
      )).map(sponsorListingModelToEntity).toList();

  @override
  Future<List<SponsorPackage>> packages() async =>
      (await _api.packages()).map(sponsorPackageModelToEntity).toList();

  @override
  Future<List<SponsorPlacement>> placements() async =>
      (await _api.placements()).map(sponsorPlacementModelToEntity).toList();

  @override
  Future<MissionPayoutSummary> missionPayoutSummary(
    String tournamentId,
  ) async => missionPayoutSummaryModelToEntity(
    await _api.missionPayoutSummary(tournamentId: tournamentId),
  );

  @override
  Future<List<BrandSummary>> myBrands() async =>
      (await _brandApi.myBrands()).map(brandSummaryModelToEntity).toList();

  @override
  Future<Brand> brand(String slug) async =>
      brandModelToEntity(await _brandApi.brand(slug: slug));

  @override
  Future<Brand> register({
    required String name,
    required String category,
    String? legalName,
    String? about,
    String? website,
    String? headquarters,
  }) async => brandModelToEntity(
    await _brandApi.register(
      request: BrandCreateRequest(
        name: name,
        category: category,
        legalName: legalName,
        about: about,
        website: website,
        headquarters: headquarters,
      ),
    ),
  );

  @override
  Future<Brand> update(String slug, BrandEdit edit) async => brandModelToEntity(
    await _brandApi.update(
      slug: slug,
      request: BrandUpdateRequest(
        name: edit.name,
        legalName: edit.legalName,
        about: edit.about,
        category: edit.category,
        website: edit.website,
        headquarters: edit.headquarters,
        accent: edit.accent,
        perkCode: edit.perkCode,
        perkDescription: edit.perkDescription,
        perkValidUntil: edit.perkValidUntil?.millisecondsSinceEpoch,
      ),
    ),
  );

  @override
  Future<Brand> submitForReview(String slug) async =>
      brandModelToEntity(await _brandApi.submit(slug: slug));

  @override
  Future<Brand> addMember(
    String slug,
    String nickname,
    SponsorRole role,
  ) async => brandModelToEntity(
    await _brandApi.addMember(
      slug: slug,
      request: BrandMemberAddRequest(
        nickname: nickname,
        role: roleToWire(role),
      ),
    ),
  );

  @override
  Future<Brand> changeMemberRole(
    String slug,
    int userId,
    SponsorRole role,
  ) async => brandModelToEntity(
    await _brandApi.changeMemberRole(
      slug: slug,
      userId: userId,
      request: BrandMemberRoleRequest(role: roleToWire(role)),
    ),
  );

  @override
  Future<Brand> removeMember(String slug, int userId) async =>
      brandModelToEntity(
        await _brandApi.removeMember(slug: slug, userId: userId),
      );

  @override
  Future<Brand> setBillingMember(String slug, int userId) async =>
      brandModelToEntity(
        await _brandApi.setBillingMember(slug: slug, userId: userId),
      );

  @override
  Future<BrandBudget> budget(String slug) async =>
      brandBudgetModelToEntity(await _brandApi.budget(slug: slug));

  @override
  Future<BrandDashboard> dashboard(String slug) async =>
      brandDashboardModelToEntity(await _brandApi.dashboard(slug: slug));

  @override
  Future<List<SponsorCampaign>> campaigns(String slug) async =>
      (await _brandApi.campaigns(
        slug: slug,
      )).map(sponsorCampaignModelToEntity).toList();

  @override
  Future<SponsorCampaign> campaign(String slug, int campaignId) async =>
      sponsorCampaignModelToEntity(
        await _brandApi.campaign(slug: slug, campaignId: campaignId),
      );

  @override
  Future<SponsorCampaign> createCampaign(
    String slug, {
    required String name,
    required double prizeBoostBudget,
    double missionBudget = 0,
    String? packageId,
  }) async => sponsorCampaignModelToEntity(
    await _brandApi.createCampaign(
      slug: slug,
      request: SponsorCampaignRequest(
        name: name,
        prizeBoostBudget: prizeBoostBudget,
        missionBudget: missionBudget,
        packageId: packageId,
      ),
    ),
  );

  @override
  Future<SponsorCampaign> updateCampaign(
    String slug,
    int campaignId, {
    required String name,
    required double prizeBoostBudget,
    double missionBudget = 0,
  }) async => sponsorCampaignModelToEntity(
    await _brandApi.updateCampaign(
      slug: slug,
      campaignId: campaignId,
      request: SponsorCampaignRequest(
        name: name,
        prizeBoostBudget: prizeBoostBudget,
        missionBudget: missionBudget,
      ),
    ),
  );

  @override
  Future<SponsorCampaign> launchCampaign(String slug, int campaignId) async =>
      sponsorCampaignModelToEntity(
        await _brandApi.launchCampaign(slug: slug, campaignId: campaignId),
      );

  @override
  Future<List<SponsorAvailableEvent>> availableEvents(
    String slug,
    int campaignId,
  ) async => (await _brandApi.availableEvents(
    slug: slug,
    campaignId: campaignId,
  )).map(sponsorAvailableEventModelToEntity).toList();

  @override
  Future<SponsorCampaign> attachEvents(
    String slug,
    int campaignId,
    List<String> tournamentIds,
  ) async => sponsorCampaignModelToEntity(
    await _brandApi.attachEvents(
      slug: slug,
      campaignId: campaignId,
      request: SponsorEventsAttachRequest(tournamentIds: tournamentIds),
    ),
  );

  @override
  Future<SponsorCampaign> detachEvent(
    String slug,
    int campaignId,
    String tournamentId,
  ) async => sponsorCampaignModelToEntity(
    await _brandApi.detachEvent(
      slug: slug,
      campaignId: campaignId,
      tournamentId: tournamentId,
    ),
  );

  @override
  Future<SponsorCampaign> cancelCampaign(String slug, int campaignId) async =>
      sponsorCampaignModelToEntity(
        await _brandApi.cancelCampaign(slug: slug, campaignId: campaignId),
      );

  @override
  Future<List<MissionTemplateOption>> missionCatalog() async =>
      (await _api.missionCatalog()).map(missionTemplateModelToEntity).toList();

  @override
  Future<List<MissionTemplateOption>> missionTemplates() async =>
      (await _brandApi.missionTemplates())
          .map(missionTemplateModelToEntity)
          .toList();

  @override
  Future<List<SponsorMission>> missions(String slug, int campaignId) async =>
      (await _brandApi.missions(
        slug: slug,
        campaignId: campaignId,
      )).map(sponsorMissionModelToEntity).toList();

  @override
  Future<SponsorMission> createMission(
    String slug,
    int campaignId, {
    required MissionTemplateKind template,
    String? tournamentId,
    required double rewardAmount,
    required double totalBudget,
    int threshold = 1,
    int capPerPlayer = 1,
    int? capPerDay,
    bool requiresJoinedEvent = false,
    List<String> promoCodes = const [],
  }) async => sponsorMissionModelToEntity(
    await _brandApi.createMission(
      slug: slug,
      campaignId: campaignId,
      request: SponsorMissionRequest(
        template: missionTemplateToWire(template),
        tournamentId: tournamentId,
        rewardAmount: rewardAmount,
        totalBudget: totalBudget,
        threshold: threshold,
        capPerPlayer: capPerPlayer,
        capPerDay: capPerDay,
        requiresJoinedEvent: requiresJoinedEvent,
        promoCodes: promoCodes,
      ),
    ),
  );

  @override
  Future<void> deleteMission(String slug, int campaignId, int missionId) =>
      _brandApi.deleteMission(
        slug: slug,
        campaignId: campaignId,
        missionId: missionId,
      );

  @override
  Future<List<MissionClaim>> myClaims() async =>
      (await _missionApi.mine()).map(missionClaimModelToEntity).toList();

  @override
  Future<MissionClaim> claimMission(int claimId) async =>
      missionClaimModelToEntity(await _missionApi.claim(claimId: claimId));

  @override
  Future<SponsorQuiz> brandQuiz(String slug, int missionId) async =>
      sponsorQuizModelToEntity(
        await _brandApi.quiz(slug: slug, missionId: missionId),
      );

  @override
  Future<SponsorQuiz> saveQuiz(
    String slug,
    int missionId,
    QuizDraft draft,
  ) async => sponsorQuizModelToEntity(
    await _brandApi.saveQuiz(
      slug: slug,
      missionId: missionId,
      request: SponsorQuizSaveRequest(
        title: draft.title,
        passScore: draft.passScore,
        questions: draft.questions
            .map(
              (question) => SponsorQuizQuestionModel(
                prompt: question.prompt,
                options: question.options,
                correctIndex: question.correctIndex ?? 0,
              ),
            )
            .toList(),
      ),
    ),
  );

  @override
  Future<SponsorQuiz> submitQuiz(String slug, int missionId) async =>
      sponsorQuizModelToEntity(
        await _brandApi.submitQuiz(slug: slug, missionId: missionId),
      );

  @override
  Future<QuizAttempt> quiz(int missionId) async =>
      quizAttemptModelToEntity(await _missionApi.quiz(missionId: missionId));

  @override
  Future<QuizResult> answerQuiz(int missionId, List<int> answers) async =>
      quizResultModelToEntity(
        await _missionApi.answer(
          missionId: missionId,
          request: QuizAnswersRequest(answers: answers),
        ),
      );

  @override
  Future<ConsentOffer> consentOffer(int missionId) async =>
      consentOfferModelToEntity(
        await _missionApi.consentOffer(missionId: missionId),
      );

  @override
  Future<SponsorConsent> grantConsent(int missionId) async =>
      sponsorConsentModelToEntity(
        await _missionApi.grantConsent(missionId: missionId),
      );

  @override
  Future<List<SponsorConsent>> myConsents() async =>
      (await _missionApi.consents()).map(sponsorConsentModelToEntity).toList();

  @override
  Future<SponsorConsent> withdrawConsent(int consentId) async =>
      sponsorConsentModelToEntity(
        await _missionApi.withdrawConsent(consentId: consentId),
      );

  @override
  Future<List<MediaConsentOffer>> mediaConsentOffers(
    String tournamentId,
  ) async => (await _missionApi.mediaConsentOffers(
    tournamentId: tournamentId,
  )).map(mediaConsentOfferModelToEntity).toList();

  @override
  Future<SponsorConsent> grantMediaConsent(
    int campaignId,
    SponsorConsentPurpose purpose,
  ) async => sponsorConsentModelToEntity(
    await _missionApi.grantMediaConsent(
      request: MediaConsentRequest(
        campaignId: campaignId,
        purpose: purpose.wireName,
      ),
    ),
  );

  @override
  Future<List<SponsorConsent>> brandConsents(String slug) async =>
      (await _brandApi.consents(
        slug: slug,
      )).map(sponsorConsentModelToEntity).toList();

  @override
  Future<Brand> uploadLogo(
    String slug,
    List<int> bytes, {
    required String filename,
    required String contentType,
  }) async => brandModelToEntity(
    await _brandApi.uploadLogo(
      slug: slug,
      file: MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: MediaType.parse(contentType),
      ),
    ),
  );

  @override
  Future<SponsorStatementPage> statement(
    String slug, {
    int? campaignId,
    String? after,
  }) async => sponsorStatementPageModelToEntity(
    await _brandApi.statement(slug: slug, campaignId: campaignId, after: after),
  );

  @override
  Future<BrandStatementCsv> statementCsv(String slug, {int? campaignId}) async {
    final response = await _brandApi.statementCsv(
      slug: slug,
      campaignId: campaignId,
    );

    return BrandStatementCsv(
      text: response.data,
      // Dio lower-cases header names; the value is the server's own `true`.
      isTruncated:
          response.response.headers.value('x-statement-truncated') == 'true',
    );
  }
}

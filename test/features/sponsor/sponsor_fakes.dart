import 'dart:async';

import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Records what was asked for, and answers with whatever the test set up.
///
/// The repository is the only boundary a widget test stubs: the real use cases,
/// the real providers and the real page all still run, so a test failing here
/// means the screen is wrong rather than the mock being wrong.
class FakeSponsorRepository implements SponsorRepository {
  final List<String> pageCalls = [];

  int directoryCalls = 0;
  int packagesCalls = 0;
  int placementsCalls = 0;

  SponsorProfile? nextPage;
  List<SponsorListing> nextDirectory = const [];
  List<SponsorPackage> nextPackages = const [];
  List<SponsorPlacement> nextPlacements = const [];
  MissionPayoutSummary nextPayoutSummary = const MissionPayoutSummary(
    claimedToday: 0,
    paidToday: 0,
    paidTotal: 0,
    players: 0,
  );

  /// Thrown by every call until it is cleared.
  ///
  /// Persistent, not one-shot, unlike `FakeResponsibleRepository.failNext`:
  /// Riverpod retries a provider that threw, so a fake that fails once and
  /// then succeeds leaves the widget in `AsyncData` and the error state
  /// untestable. The other fake gets away with one-shot because it stubs
  /// writes fired from a controller, which nothing retries.
  Object? failWith;

  /// Like [failWith] but for one read only, so a test can break the campaigns
  /// or the budget while the brand itself still loads.
  Object? failCampaignsWith;
  Object? failBudgetWith;

  /// Breaks only the add-events dialog's list read.
  Object? failAvailableWith;

  /// Breaks only a Load more — the first statement page still answers, so the
  /// block is on screen with rows when the second read fails.
  Object? failStatementMoreWith;

  /// Refuses only the attach, so the list can be read again afterwards.
  Object? failAttachWith;

  /// How many times the dialog's list was read.
  int availableCalls = 0;

  /// Holds the read open until completed, so a test can look at the loading
  /// state — a fake that answers at once never shows one.
  Completer<void>? holdCampaigns;
  Completer<void>? holdBudget;

  /// Holds the public page's read open, for its first-load skeleton.
  Completer<void>? holdPage;

  @override
  Future<SponsorProfile> page(String slug) async {
    pageCalls.add(slug);

    await holdPage?.future;

    _maybeFail();

    return nextPage ?? sponsorProfileFixture();
  }

  final List<String> pageOpenCalls = [];
  final List<String> perkCopyCalls = [];

  @override
  Future<void> recordPageOpen(String slug) async {
    pageOpenCalls.add(slug);

    _maybeFail();
  }

  @override
  Future<void> recordPerkCopy(String slug) async {
    perkCopyCalls.add(slug);

    _maybeFail();
  }

  /// Every batch the sponsor beacon sent, in order.
  final List<List<SponsorBeaconEvent>> beaconBatches = [];

  @override
  Future<void> recordBeacons(List<SponsorBeaconEvent> events) async {
    beaconBatches.add(events);

    _maybeFail();
  }

  @override
  Future<List<SponsorListing>> directory({int page = 0}) async {
    directoryCalls++;

    _maybeFail();

    return nextDirectory;
  }

  @override
  Future<List<SponsorPackage>> packages() async {
    packagesCalls++;

    _maybeFail();

    return nextPackages;
  }

  @override
  Future<List<SponsorPlacement>> placements() async {
    placementsCalls++;

    _maybeFail();

    return nextPlacements;
  }

  @override
  Future<MissionPayoutSummary> missionPayoutSummary(String tournamentId) async {
    _maybeFail();

    return nextPayoutSummary;
  }

  // ---- the brand's own side -------------------------------------------

  final List<String> brandCalls = [];

  List<BrandSummary> nextMyBrands = const [];
  Brand? nextBrand;
  BrandBudget nextBudget = const BrandBudget();
  BrandEdit? lastEdit;
  List<int>? lastLogoBytes;
  String? lastLogoContentType;

  /// How many times the cabinet list and one brand's budget were read.
  int myBrandsCalls = 0;
  int budgetCalls = 0;

  @override
  Future<List<BrandSummary>> myBrands() async {
    myBrandsCalls += 1;
    _maybeFail();

    return nextMyBrands;
  }

  BrandDashboard nextDashboard = const BrandDashboard();

  // ---- campaigns -------------------------------------------------------

  /// Kept as a list rather than a canned answer per call: the block launches a
  /// campaign and then re-reads the list, and a stub answering the same thing
  /// twice would let a broken write pass.
  List<SponsorCampaign> nextCampaigns = const [];

  final List<int> launched = [];
  final List<int> cancelled = [];
  SponsorCampaignRequestLog? lastCampaignWrite;

  /// How many times the campaigns were read — a refusal that names a stale
  /// campaign must make the reader look again.
  int campaignsCalls = 0;

  @override
  Future<List<SponsorCampaign>> campaigns(String slug) async {
    campaignsCalls += 1;
    await holdCampaigns?.future;
    _maybeFail();

    final failure = failCampaignsWith;

    if (failure != null) throw failure;

    return nextCampaigns;
  }

  @override
  Future<SponsorCampaign> campaign(String slug, int campaignId) async {
    campaignCalls += 1;
    _maybeFail();

    return nextCampaigns.firstWhere((row) => row.id == campaignId);
  }

  @override
  Future<SponsorCampaign> createCampaign(
    String slug, {
    required String name,
    required double prizeBoostBudget,
    double missionBudget = 0,
    String? packageId,
  }) async {
    _maybeFail();

    lastCampaignWrite = SponsorCampaignRequestLog(
      name: name,
      prizeBoostBudget: prizeBoostBudget,
      missionBudget: missionBudget,
      packageId: packageId,
    );

    final created = SponsorCampaign(
      id: nextCampaigns.length + 1,
      name: name,
      packageId: packageId,
      status: .draft,
      prizeBoostBudget: prizeBoostBudget,
      missionBudget: missionBudget,
      remainingBudget: prizeBoostBudget,
    );

    nextCampaigns = [created, ...nextCampaigns];

    return created;
  }

  /// When set, an update answers this campaign and writes nothing back, so a
  /// page that read the campaign again would still see the old one.
  SponsorCampaign Function(SponsorCampaign saved)? updateAnswer;

  @override
  Future<SponsorCampaign> updateCampaign(
    String slug,
    int campaignId, {
    required String name,
    required double prizeBoostBudget,
    double missionBudget = 0,
  }) async {
    _maybeFail();

    lastCampaignWrite = SponsorCampaignRequestLog(
      name: name,
      prizeBoostBudget: prizeBoostBudget,
      missionBudget: missionBudget,
    );

    final answer = updateAnswer;

    if (answer != null) {
      return answer(
        nextCampaigns
            .firstWhere((row) => row.id == campaignId)
            .copyWith(
              name: name,
              prizeBoostBudget: prizeBoostBudget,
              missionBudget: missionBudget,
            ),
      );
    }

    return _replace(
      campaignId,
      (row) => row.copyWith(
        name: name,
        prizeBoostBudget: prizeBoostBudget,
        missionBudget: missionBudget,
      ),
    );
  }

  @override
  Future<SponsorCampaign> launchCampaign(String slug, int campaignId) async {
    _maybeFail();

    launched.add(campaignId);

    return _replace(campaignId, (row) => row.copyWith(status: .live));
  }

  /// What the add-events dialog is offered.
  List<SponsorAvailableEvent> nextAvailable = const [];

  final List<List<String>> attached = [];
  final List<String> detached = [];

  /// How many times one campaign was read by id. The attach and detach answers
  /// are the new state, so a test counts that no read follows them.
  int campaignCalls = 0;

  @override
  Future<List<SponsorAvailableEvent>> availableEvents(
    String slug,
    int campaignId,
  ) async {
    availableCalls += 1;
    _maybeFail();

    final failure = failAvailableWith;

    if (failure != null) throw failure;

    return nextAvailable;
  }

  /// Answers a campaign that is NOT written back to [nextCampaigns], so a page
  /// that read again instead of adopting the answer would show the old events.
  @override
  Future<SponsorCampaign> attachEvents(
    String slug,
    int campaignId,
    List<String> tournamentIds,
  ) async {
    _maybeFail();

    final refusal = failAttachWith;

    if (refusal != null) throw refusal;

    attached.add(tournamentIds);

    final row = nextCampaigns.firstWhere((row) => row.id == campaignId);

    return row.copyWith(
      events: [
        ...row.events,
        for (final offered in nextAvailable)
          if (tournamentIds.contains(offered.tournament.id))
            SponsorCampaignEvent(
              tournamentId: offered.tournament.id,
              tournament: offered.tournament,
            ),
      ],
    );
  }

  @override
  Future<SponsorCampaign> detachEvent(
    String slug,
    int campaignId,
    String tournamentId,
  ) async {
    _maybeFail();

    detached.add(tournamentId);

    final row = nextCampaigns.firstWhere((row) => row.id == campaignId);

    return row.copyWith(
      events: row.events
          .where((event) => event.tournamentId != tournamentId)
          .toList(),
    );
  }

  @override
  Future<SponsorCampaign> cancelCampaign(String slug, int campaignId) async {
    _maybeFail();

    cancelled.add(campaignId);

    return _replace(campaignId, (row) => row.copyWith(status: .cancelled));
  }

  // ---- missions --------------------------------------------------------

  List<MissionTemplateOption> nextTemplates = const [
    MissionTemplateOption(
      template: .finishEvent,
      category: 'PRESENCE',
      integrity: 'NON_PLAY',
      isEventScoped: true,
      isAvailable: true,
    ),
    MissionTemplateOption(
      template: .playGames,
      category: 'PRESENCE',
      integrity: 'NON_PLAY',
      isEventScoped: true,
      defaultThreshold: 3,
      isThresholdSettable: true,
      isAvailable: true,
    ),
  ];

  List<SponsorMission> nextMissions = const [];
  List<MissionClaim> nextClaims = const [];
  final List<int> claimed = [];
  final List<int> deletedMissions = [];

  /// What the public catalog on `/sponsors` answers.
  List<MissionTemplateOption> nextCatalog = const [];
  int catalogCalls = 0;

  @override
  Future<List<MissionTemplateOption>> missionCatalog() async {
    catalogCalls++;

    _maybeFail();

    return nextCatalog;
  }

  @override
  Future<List<MissionTemplateOption>> missionTemplates() async {
    _maybeFail();

    return nextTemplates;
  }

  @override
  Future<List<SponsorMission>> missions(String slug, int campaignId) async {
    _maybeFail();

    return nextMissions;
  }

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
  }) async {
    _maybeFail();

    lastPromoCodes = promoCodes;

    final created = SponsorMission(
      id: nextMissions.length + 1,
      template: template,
      status: .draft,
      tournamentId: tournamentId,
      rewardAmount: rewardAmount,
      totalBudget: totalBudget,
      threshold: threshold,
    );

    nextMissions = [...nextMissions, created];

    return created;
  }

  @override
  Future<void> deleteMission(String slug, int campaignId, int missionId) async {
    _maybeFail();

    deletedMissions.add(missionId);
    nextMissions = nextMissions.where((row) => row.id != missionId).toList();
  }

  @override
  Future<List<MissionClaim>> myClaims() async {
    _maybeFail();

    return nextClaims;
  }

  @override
  Future<MissionClaim> claimMission(int claimId) async {
    _maybeFail();

    claimed.add(claimId);

    final updated = nextClaims
        .map((row) => row.claimId == claimId ? row.copyWith(state: .paid) : row)
        .toList();

    nextClaims = updated;

    return updated.firstWhere((row) => row.claimId == claimId);
  }

  SponsorCampaign _replace(
    int campaignId,
    SponsorCampaign Function(SponsorCampaign) change,
  ) {
    final updated = nextCampaigns
        .map((row) => row.id == campaignId ? change(row) : row)
        .toList();

    nextCampaigns = updated;

    return updated.firstWhere((row) => row.id == campaignId);
  }

  @override
  Future<BrandDashboard> dashboard(String slug) async {
    _maybeFail();

    return nextDashboard;
  }

  @override
  Future<Brand> brand(String slug) async {
    brandCalls.add(slug);

    _maybeFail();

    return nextBrand ?? brandFixture();
  }

  @override
  Future<Brand> register({
    required String name,
    required String category,
    String? legalName,
    String? about,
    String? website,
    String? headquarters,
  }) async {
    _maybeFail();

    return nextBrand ?? brandFixture(name: name);
  }

  @override
  Future<Brand> update(String slug, BrandEdit edit) async {
    lastEdit = edit;

    _maybeFail();

    return nextBrand ?? brandFixture();
  }

  @override
  Future<Brand> submitForReview(String slug) async {
    _maybeFail();

    return nextBrand ?? brandFixture(status: .pendingReview);
  }

  // ---- the team ----------------------------------------------------------

  /// What each team call was asked, in order: `add:nick:ROLE`, `role:id:ROLE`,
  /// `remove:id`, `billing:id`.
  final List<String> teamCalls = [];

  /// Thrown by the next team call only, then cleared — a team write is fired
  /// from a button, which nothing retries.
  Object? failTeamNext;

  /// What a team call answers with; the brand fixture when unset.
  Brand? nextTeamBrand;

  Future<Brand> _team(String call) async {
    teamCalls.add(call);

    final failure = failTeamNext;

    if (failure != null) {
      failTeamNext = null;

      throw failure;
    }

    return nextTeamBrand ?? nextBrand ?? brandFixture();
  }

  @override
  Future<Brand> addMember(String slug, String nickname, SponsorRole role) =>
      _team('add:$nickname:${role.name}');

  @override
  Future<Brand> changeMemberRole(String slug, int userId, SponsorRole role) =>
      _team('role:$userId:${role.name}');

  @override
  Future<Brand> removeMember(String slug, int userId) =>
      _team('remove:$userId');

  @override
  Future<Brand> setBillingMember(String slug, int userId) =>
      _team('billing:$userId');

  @override
  Future<BrandBudget> budget(String slug) async {
    budgetCalls += 1;
    await holdBudget?.future;
    _maybeFail();

    final failure = failBudgetWith;

    if (failure != null) throw failure;

    return nextBudget;
  }

  // ---- statement -------------------------------------------------------

  /// Pages by index, served in order; a page past the end answers empty.
  List<SponsorStatementPage> nextStatementPages = const [];
  String nextStatementCsv = '';

  /// Whether the download says the server stopped at its ceiling.
  bool isStatementCsvTruncated = false;

  /// One entry per read: the campaign filter and the cursor asked for.
  final List<({int? campaignId, String? after})> statementCalls = [];
  final List<int?> csvCalls = [];

  /// Holds a statement read past page 0, or the CSV read, open until completed,
  /// so a test can leave while it is in flight.
  Completer<void>? holdStatementMore;
  Completer<void>? holdCsv;

  @override
  Future<SponsorStatementPage> statement(
    String slug, {
    int? campaignId,
    String? after,
  }) async {
    statementCalls.add((campaignId: campaignId, after: after));

    _maybeFail();

    // The cursor this fake issues is the index of the page it hands back, so
    // a test reads the pages in order without having to mint ledger tokens.
    final index = after == null ? 0 : (int.tryParse(after) ?? 0);

    if (index > 0) {
      await holdStatementMore?.future;

      if (failStatementMoreWith case final failure?) throw failure;
    }

    return index < nextStatementPages.length
        ? nextStatementPages[index]
        : const SponsorStatementPage();
  }

  @override
  Future<BrandStatementCsv> statementCsv(String slug, {int? campaignId}) async {
    csvCalls.add(campaignId);

    _maybeFail();
    await holdCsv?.future;

    return BrandStatementCsv(
      text: nextStatementCsv,
      isTruncated: isStatementCsvTruncated,
    );
  }

  // ---- quiz and consent ------------------------------------------------

  /// What the last `createMission` was handed as a code pool.
  List<String> lastPromoCodes = const [];

  SponsorQuiz? nextQuiz;
  QuizAttempt? nextAttempt;
  QuizResult nextQuizResult = const QuizResult();
  ConsentOffer? nextConsentOffer;
  List<SponsorConsent> nextConsents = const [];

  final List<QuizDraft> savedQuizzes = [];
  final List<int> submittedQuizzes = [];
  final List<List<int>> answered = [];
  final List<int> granted = [];
  final List<int> withdrawn = [];

  @override
  Future<SponsorQuiz> brandQuiz(String slug, int missionId) async {
    _maybeFail();

    return nextQuiz ?? SponsorQuiz(missionId: missionId, status: .draft);
  }

  @override
  Future<SponsorQuiz> saveQuiz(
    String slug,
    int missionId,
    QuizDraft draft,
  ) async {
    _maybeFail();

    savedQuizzes.add(draft);

    // What the server does with a save, so a test can see it: any edit puts
    // the quiz back to draft, because approval was of the text that changed.
    final saved = SponsorQuiz(
      missionId: missionId,
      status: .draft,
      title: draft.title,
      passScore: draft.passScore,
      isEditable: true,
      questions: draft.questions,
    );

    nextQuiz = saved;

    return saved;
  }

  @override
  Future<SponsorQuiz> submitQuiz(String slug, int missionId) async {
    _maybeFail();

    submittedQuizzes.add(missionId);

    final sent = (nextQuiz ?? SponsorQuiz(missionId: missionId, status: .draft))
        .copyWith(status: .pendingReview, isEditable: false);

    nextQuiz = sent;

    return sent;
  }

  @override
  Future<QuizAttempt> quiz(int missionId) async {
    _maybeFail();

    return nextAttempt ?? QuizAttempt(missionId: missionId);
  }

  @override
  Future<QuizResult> answerQuiz(int missionId, List<int> answers) async {
    _maybeFail();

    answered.add(answers);

    return nextQuizResult;
  }

  @override
  Future<ConsentOffer> consentOffer(int missionId) async {
    _maybeFail();

    return nextConsentOffer ?? ConsentOffer(missionId: missionId);
  }

  @override
  Future<SponsorConsent> grantConsent(int missionId) async {
    _maybeFail();

    granted.add(missionId);

    return const SponsorConsent(id: 1);
  }

  @override
  Future<List<SponsorConsent>> myConsents() async {
    _maybeFail();

    return nextConsents;
  }

  @override
  Future<SponsorConsent> withdrawConsent(int consentId) async {
    _maybeFail();

    final refusal = failWithdrawWith;

    if (refusal != null) throw refusal;

    withdrawn.add(consentId);

    // Withdrawn, not deleted: the row stays and the date is what changes.
    final updated = nextConsents
        .map(
          (row) => row.id == consentId
              ? row.copyWith(withdrawnAt: DateTime(2026, 8, 24))
              : row,
        )
        .toList();

    nextConsents = updated;

    // A media consent lives in the offers, not in the player's list.
    nextMediaOffers = nextMediaOffers
        .map(
          (offer) => offer.consentId == consentId
              ? offer.copyWith(isGranted: false, consentId: null)
              : offer,
        )
        .toList();

    return updated.firstWhere(
      (row) => row.id == consentId,
      orElse: () => SponsorConsent(id: consentId),
    );
  }

  // ---- media consents --------------------------------------------------

  /// What the winner is offered, one per purpose.
  List<MediaConsentOffer> nextMediaOffers = const [];

  /// Who the brand's own list names.
  List<SponsorConsent> nextBrandConsents = const [];

  /// How many times the offers were read.
  int mediaOfferCalls = 0;

  final List<(int, SponsorConsentPurpose)> mediaGrants = [];

  /// Thrown by a grant, which then records nothing.
  Object? failGrantWith;

  /// Thrown by a grant AFTER it was recorded: the server's unique key refusing
  /// the second of two concurrent first grants, which did land.
  Object? failGrantAfterRecording;

  /// Thrown by a withdrawal, which then records nothing.
  Object? failWithdrawWith;

  /// Holds a grant open, so a test can look at the button while it is in flight.
  Completer<void>? holdGrant;

  @override
  Future<List<MediaConsentOffer>> mediaConsentOffers(
    String tournamentId,
  ) async {
    mediaOfferCalls += 1;

    _maybeFail();

    return nextMediaOffers;
  }

  @override
  Future<SponsorConsent> grantMediaConsent(
    int campaignId,
    SponsorConsentPurpose purpose,
  ) async {
    await holdGrant?.future;

    final failure = failGrantWith;

    if (failure != null) throw failure;

    mediaGrants.add((campaignId, purpose));

    nextMediaOffers = nextMediaOffers
        .map(
          (offer) => offer.purpose == purpose
              ? offer.copyWith(
                  isGranted: true,
                  consentId: 100 + mediaGrants.length,
                  grantedAt: DateTime(2020, 10, 3),
                )
              : offer,
        )
        .toList();

    final landed = failGrantAfterRecording;

    if (landed != null) throw landed;

    return SponsorConsent(id: 100 + mediaGrants.length);
  }

  @override
  Future<List<SponsorConsent>> brandConsents(String slug) async {
    _maybeFail();

    return nextBrandConsents;
  }

  @override
  Future<Brand> uploadLogo(
    String slug,
    List<int> bytes, {
    required String filename,
    required String contentType,
  }) async {
    lastLogoBytes = bytes;
    lastLogoContentType = contentType;

    _maybeFail();

    return nextBrand ?? brandFixture();
  }

  void _maybeFail() {
    final failure = failWith;

    if (failure != null) throw failure;
  }
}

/// One upcoming event of the brand, as the add-events dialog is offered it.
SponsorAvailableEvent availableEventFixture(
  String id, {
  String? name,
  int players = 12,
  EventClass eventClass = EventClass.rated,
  SponsorEventBlockedReason? blockedReason,
}) => SponsorAvailableEvent(
  tournament: SponsorEvent(
    id: id,
    name: name ?? 'Event $id',
    slug: id,
    speed: .blitz,
    timeBaseMs: 180000,
    timeIncrementMs: 2000,
    startsAt: DateTime.utc(2031, 5, 4, 18),
    status: .scheduled,
    players: players,
    eventClass: eventClass,
  ),
  blockedReason: blockedReason,
);

/// A verified brand with one past event — the shape the page is drawn against.
SponsorProfile sponsorProfileFixture({
  List<SponsorEvent> live = const [],
  List<SponsorEvent> upcoming = const [],
  List<SponsorEvent>? past,
  SponsorPerk? perk = const SponsorPerk(
    code: 'NW-CHESS15',
    description: '15% off Nordwing flights.',
  ),
  SponsorPerson? person = const SponsorPerson(
    userId: 152,
    nickname: 'm.lindqvist',
    name: 'Maja Lindqvist',
    role: .owner,
    acceptsMessages: true,
  ),
  SponsorStats stats = const SponsorStats(
    addedToPrizePools: 24500,
    tournamentsSponsored: 12,
    playersReached: 8420,
    biggestPrizePool: 5000,
  ),
}) => SponsorProfile(
  slug: 'nordwing',
  name: 'NORDWING',
  about: 'Scandinavian airline backing competitive rapid chess across Europe.',
  accent: '#c9d645',
  isVerified: true,
  categoryLabel: 'Aviation · travel',
  sponsorSince: DateTime.utc(2024, 3, 12),
  company: const SponsorCompany(
    legalName: 'Nordwing Aviation AB',
    industry: 'Aviation · travel',
    headquarters: 'Stockholm, Sweden',
    website: 'https://nordwing.example.com',
    isVerified: true,
  ),
  perk: perk,
  stats: stats,
  live: live,
  upcoming: upcoming,
  past: past ?? [sponsorEventFixture()],
  totalTournaments: live.length + upcoming.length + (past?.length ?? 1),
  person: person,
);

SponsorEvent sponsorEventFixture({
  String id = 'tourney000001',
  String name = 'Nordwing Weekly Arena #11',
  int players = 743,
  double pool = 1500,
  String? winnerNickname = 'dr_caro_kann',
  DateTime? endsAt,
}) => SponsorEvent(
  id: id,
  name: name,
  slug: 'nwa11',
  speed: .blitz,
  timeBaseMs: 180000,
  timeIncrementMs: 0,
  startsAt: DateTime.utc(2026, 5, 31, 18),
  players: players,
  pool: pool,
  sponsorBoost: 500,
  winnerNickname: winnerNickname,
  endsAt: endsAt,
);

/// A verified brand with one owner who also holds the budget.
Brand brandFixture({
  String name = 'NORDWING',
  SponsorStatus status = SponsorStatus.verified,
  SponsorRole myRole = SponsorRole.owner,
  List<BrandMember>? members,
}) => Brand(
  id: 42,
  slug: 'nordwing',
  name: name,
  legalName: 'Nordwing Aviation AB',
  category: 'AVIATION_TRAVEL',
  categoryLabel: 'Aviation · travel',
  categoryPolicy: .allowed,
  status: status,
  accent: '#c9d645',
  website: 'https://nordwing.example.com',
  headquarters: 'Stockholm, Sweden',
  canSpend: status.canSpend,
  myRole: myRole,
  members:
      members ??
      const [
        BrandMember(
          userId: 1,
          nickname: 'm.lindqvist',
          role: SponsorRole.owner,
          isBilling: true,
        ),
      ],
);

BrandSummary brandSummaryFixture({
  String slug = 'nordwing',
  String name = 'NORDWING',
  String? logoUrl,
  SponsorStatus status = SponsorStatus.verified,
  SponsorRole myRole = SponsorRole.owner,
}) => BrandSummary(
  id: 42,
  slug: slug,
  name: name,
  logoUrl: logoUrl,
  accent: '#c9d645',
  status: status,
  myRole: myRole,
  canSpend: status.canSpend,
);

/// The three tiers as the server sends them: one self-serve, one featured,
/// one priced in a conversation.
List<SponsorPackage> sponsorPackagesFixture() => const [
  SponsorPackage(
    id: 'event',
    name: 'Event Sponsor',
    fromUsd: 500,
    per: 'event',
    isSelfServe: true,
    minBudget: 500,
    features: [
      'Branded tournament header & lobby badge',
      'Pinned row in the sponsored table',
      'Prize-fund contribution in escrow',
    ],
  ),
  SponsorPackage(
    id: 'series',
    name: 'Series Partner',
    fromUsd: 2500,
    per: 'month',
    isFeatured: true,
    isSelfServe: true,
    minBudget: 2500,
    periodDays: 30,
    features: [
      'Everything in Event Sponsor',
      'Puzzle missions for your players',
      '30-day campaign term',
    ],
  ),
  SponsorPackage(
    id: 'title',
    name: 'Title Partner',
    features: [
      'Everything in Series Partner',
      'Board watermark in sponsored games',
    ],
  ),
];

/// The nine placements in the server's order — what the board draws.
List<SponsorPlacement> sponsorPlacementsFixture() => const [
  SponsorPlacement(id: 'tournamentBranding', isLive: true),
  SponsorPlacement(id: 'tournamentSidebar', isLive: true),
  SponsorPlacement(id: 'sponsorPage', isLive: true),
  SponsorPlacement(id: 'promoCodes', isLive: true),
  SponsorPlacement(id: 'winnerBadge', isLive: true),
  SponsorPlacement(id: 'boardWatermark'),
  SponsorPlacement(id: 'puzzle'),
  SponsorPlacement(id: 'broadcast'),
  SponsorPlacement(id: 'dashboard', isLive: true),
];

/// What the fake was asked to write, so a test can assert the sum that left
/// the dialog rather than the sum it typed.
class SponsorCampaignRequestLog {
  const SponsorCampaignRequestLog({
    required this.name,
    required this.prizeBoostBudget,
    this.missionBudget = 0,
    this.packageId,
  });

  final String name;
  final double prizeBoostBudget;
  final double missionBudget;

  /// What the repository was handed. An update never hands one over.
  final String? packageId;
}

/// One offer to a winner, in the state the server would send it.
MediaConsentOffer mediaOfferFixture(
  SponsorConsentPurpose purpose, {
  bool isGranted = false,
  int? consentId,
}) => MediaConsentOffer(
  campaignId: 7,
  sponsorSlug: 'nordwing',
  sponsorName: 'Nordwing',
  tournamentId: 'tourney000001',
  place: 2,
  purpose: purpose,
  shares: purpose == .winnerBadge
      ? 'nickname,avatar,placing'
      : 'nickname,placing',
  text: 'Server wording for ${purpose.wireName}.',
  textVersion: '2026-10-17',
  isGranted: isGranted,
  consentId: consentId,
  grantedAt: isGranted ? DateTime(2020, 10, 3) : null,
);

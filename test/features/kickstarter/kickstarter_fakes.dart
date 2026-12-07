import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// The creator-facing repository, recording what it was sent (EG-875).
class FakeKickstarterRepository implements KickstarterRepository {
  FakeKickstarterRepository({
    this.dashboardResult,
    this.isConfirmValid = true,
    this.landingResult,
  });

  /// The landing to answer with; a pre-launch one with nothing set when null.
  final KickstarterLanding? landingResult;
  final subscriptions = <({String email, String? refTag})>[];
  final votes = <int>[];

  /// The dashboard to answer with; null answers 404, as for an account with
  /// no application.
  final CreatorDashboard? dashboardResult;
  final bool isConfirmValid;
  final applications = <CreatorApplication>[];
  final confirmedTokens = <String>[];
  final publications = <String>[];

  @override
  Future<KickstarterCampaign> campaign() async =>
      const KickstarterCampaign(status: .prelaunch);

  @override
  Future<KickstarterLanding> landing() async =>
      landingResult ??
      const KickstarterLanding(
        campaign: KickstarterCampaign(status: .prelaunch),
        faq: [],
        tiers: [],
      );

  @override
  Future<void> subscribe({
    required String email,
    String? refTag,
    String? honeypot,
  }) async => subscriptions.add((email: email, refTag: refTag));

  @override
  Future<void> confirmSubscription(String token) async =>
      confirmedTokens.add(token);

  /// Keeps the first vote, as the server does.
  @override
  Future<KickstarterPoll> vote(int optionIndex, {String? email}) async {
    if (votes.isEmpty) votes.add(optionIndex);

    final poll = landingResult!.poll!;

    return poll.copyWith(
      counts: [
        for (final (index, count) in poll.counts.indexed)
          index == votes.first ? count + 1 : count,
      ],
      myChoice: votes.first,
    );
  }

  @override
  Future<String> shareLink() async => 'https://playinchess.com/r/root';

  /// The backer the account has, or none; [linkCodes] records the emails a
  /// code was asked for, and only [validCode] links.
  MyBacker backer = const MyBacker(
    isLinked: false,
    isActive: false,
    showPublicly: false,
  );
  final linkCodes = <String>[];
  String validCode = '123456';
  BackerWall wallResult = const BackerWall(
    entries: [],
    total: 0,
    page: 0,
    pageSize: 48,
  );

  @override
  Future<BackerWall> backers({int page = 0, String? query}) async => wallResult;

  @override
  Future<MyBacker> myBacker() async => backer;

  @override
  Future<void> requestBackerLink(String email) async => linkCodes.add(email);

  @override
  Future<void> confirmBackerLink(String code) async {
    if (code != validCode) {
      throw const KickstarterException('That code is not right');
    }

    backer = const MyBacker(
      isLinked: true,
      isActive: true,
      tier: 'Early bird',
      badge: BackerBadgeInfo(
        label: 'Kickstarter Backer',
        icon: 'rocket',
        tier: 'Early bird',
      ),
      showPublicly: false,
    );
  }

  @override
  Future<void> updateBackerWall({
    required bool showPublicly,
    String? publicName,
  }) async => backer = backer.copyWith(
    showPublicly: showPublicly,
    publicName: publicName,
  );

  @override
  Future<void> apply(CreatorApplication application) async =>
      applications.add(application);

  @override
  Future<void> confirmApplication(String token) async {
    confirmedTokens.add(token);

    if (!isConfirmValid) {
      throw const KickstarterException('not valid', statusCode: 404);
    }
  }

  @override
  Future<CreatorDashboard> dashboard() async =>
      dashboardResult ??
      (throw const KickstarterException('none', statusCode: 404));

  @override
  Future<CreatorPublication> addPublication({
    required String url,
    required CreatorPlatform platform,
    required DateTime publishedOn,
  }) async {
    publications.add(url);

    return CreatorPublication(
      id: publications.length,
      url: url,
      platform: platform,
      publishedOn: publishedOn,
      verified: false,
    );
  }
}

/// The admin repository with an in-memory creator list (EG-875).
class FakeKickstarterAdminRepository implements KickstarterAdminRepository {
  FakeKickstarterAdminRepository({List<AdminCreator> creators = const []})
    : _creators = [...creators];

  final List<AdminCreator> _creators;
  final approved = <int>[];

  @override
  Future<({int rows, int created, int updated})> importBackers(
    String csv,
  ) async => (rows: 0, created: 0, updated: 0);

  @override
  Future<List<AdminBacker>> backers() async => const [];

  @override
  Future<List<BackerBadgeTierEntry>> badgeTiers() async => const [];

  @override
  Future<List<BackerBadgeTierEntry>> saveBadgeTiers(
    List<BackerBadgeTierEntry> tiers,
  ) async => tiers;

  @override
  Future<List<AdminCreator>> creators({
    CreatorStatus? status,
    String? query,
  }) async =>
      _creators.where((c) => status == null || c.status == status).toList();

  @override
  Future<AdminCreator> approve(int id) async {
    approved.add(id);

    final index = _creators.indexWhere((c) => c.id == id);

    _creators[index] = _creators[index].copyWith(status: .approved);

    return _creators[index];
  }

  @override
  Future<AdminCreator> reject(int id) async =>
      _creators.firstWhere((c) => c.id == id).copyWith(status: .rejected);

  @override
  Future<KickstarterCampaign> campaign() async =>
      const KickstarterCampaign(status: .prelaunch);

  @override
  Future<KickstarterContent> content() async => const KickstarterContent();

  @override
  Future<KickstarterContent> saveContent(KickstarterContent content) async =>
      content;

  @override
  Future<KickstarterCampaign> updateCampaign(
    KickstarterCampaign campaign,
  ) async => campaign;

  @override
  Future<CreatorPublication> verifyPublication(
    int id, {
    required bool verified,
  }) async => throw UnimplementedError();

  @override
  Future<String> tagsCsv() async => 'tag\n';

  @override
  Future<String> subscriptionsCsv() async => 'email\n';

  @override
  Future<List<KickstarterTagResult>> results() async => const [];

  @override
  Future<KickstarterTagResult> upsertResult(
    KickstarterTagResult result,
  ) async => result;

  @override
  Future<List<KickstarterTagResult>> importResults(String csv) async =>
      const [];

  @override
  Future<List<CreatorFunnelRow>> funnel() async => const [];

  @override
  Future<CreatorPool> pool() async => const CreatorPool(
    poolCents: 0,
    totalBasisCents: 0,
    remainderCents: 0,
    shares: [],
  );

  @override
  Future<List<CreatorPayout>> payouts() async => const [];

  @override
  Future<List<CreatorPayout>> generatePayouts() async => const [];

  @override
  Future<CreatorPayout> updatePayout(
    int id, {
    required CreatorPayoutStatus status,
    DateTime? paidOn,
    String? method,
    String? comment,
  }) async => throw UnimplementedError();

  @override
  Future<String> payoutsCsv() async => 'creator\n';
}

AdminCreator adminCreator({
  int id = 1,
  CreatorStatus status = .pending,
  bool isEmailConfirmed = true,
}) => AdminCreator(
  id: id,
  nickname: 'ChessQueen',
  displayName: 'Queen',
  email: 'queen@example.com',
  country: 'DE',
  contentLanguage: 'English',
  status: status,
  isEmailConfirmed: isEmailConfirmed,
  platforms: const [
    CreatorPlatformEntry(
      platform: .youtube,
      url: 'https://youtube.com/@queen',
      audience: 12000,
    ),
  ],
  tags: const [],
  publications: const [],
);

/// Pumps [page] at `/` inside a router whose every other path names itself.
Future<void> pumpKickstarterPage(
  WidgetTester tester, {
  required Widget page,
  FakeKickstarterRepository? repository,
  FakeKickstarterAdminRepository? adminRepository,
  bool isAdmin = false,
  double width = 1440,
}) async {
  tester.view.physicalSize = Size(width, 9000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => page),
      GoRoute(
        path: '/:rest(.*)',
        builder: (_, state) => Text('page ${state.uri.path}'),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => User(id: 1, nickname: 'root', isAdmin: isAdmin),
        ),
        kickstarterRepositoryProvider.overrideWithValue(
          repository ?? FakeKickstarterRepository(),
        ),
        kickstarterAdminRepositoryProvider.overrideWithValue(
          adminRepository ?? FakeKickstarterAdminRepository(),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          builder: (_, child) => Scaffold(body: child),
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

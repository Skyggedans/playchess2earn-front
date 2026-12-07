import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/kickstarter/data/api/kickstarter_api.dart';
import 'package:playchess2earn/src/features/kickstarter/data/datasources/kickstarter_ref_local_datasource.dart';
import 'package:playchess2earn/src/features/kickstarter/data/repositories/kickstarter_repository_impl.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/usecases/kickstarter_use_cases.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'kickstarter_providers.g.dart';

/// Every call goes through the authorized client: it sends no token for a
/// guest, so the public sign-up works signed out, and the creator dashboard
/// carries the account it belongs to.
@riverpod
KickstarterRepository kickstarterRepository(Ref ref) =>
    KickstarterRepositoryImpl(
      api: KickstarterApi(
        ref.watch(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

@riverpod
KickstarterAdminRepository kickstarterAdminRepository(Ref ref) =>
    KickstarterAdminRepositoryImpl(
      api: KickstarterAdminApi(
        ref.watch(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

@riverpod
KickstarterRefLocalDataSource kickstarterRefLocalDataSource(Ref ref) =>
    const KickstarterRefLocalDataSource();

@riverpod
ApplyAsCreatorUseCase applyAsCreatorUseCase(Ref ref) =>
    ApplyAsCreatorUseCase(repository: ref.watch(kickstarterRepositoryProvider));

@riverpod
ConfirmCreatorApplicationUseCase confirmCreatorApplicationUseCase(Ref ref) =>
    ConfirmCreatorApplicationUseCase(
      repository: ref.watch(kickstarterRepositoryProvider),
    );

@riverpod
GetCreatorDashboardUseCase getCreatorDashboardUseCase(Ref ref) =>
    GetCreatorDashboardUseCase(
      repository: ref.watch(kickstarterRepositoryProvider),
    );

@riverpod
AddCreatorPublicationUseCase addCreatorPublicationUseCase(Ref ref) =>
    AddCreatorPublicationUseCase(
      repository: ref.watch(kickstarterRepositoryProvider),
    );

@riverpod
GetKickstarterCampaignUseCase getKickstarterCampaignUseCase(Ref ref) =>
    GetKickstarterCampaignUseCase(
      repository: ref.watch(kickstarterRepositoryProvider),
    );

@riverpod
ManageKickstarterUseCase manageKickstarterUseCase(Ref ref) =>
    ManageKickstarterUseCase(
      repository: ref.watch(kickstarterAdminRepositoryProvider),
    );

/// The signed-in creator's dashboard.
@riverpod
Future<CreatorDashboard> creatorDashboard(Ref ref) =>
    ref.watch(getCreatorDashboardUseCaseProvider)();

/// The campaign's public state; pre-launch with nothing set when the server
/// cannot be read, so a page never blanks over it.
@riverpod
Future<KickstarterCampaign> kickstarterCampaign(Ref ref) async {
  try {
    return await ref.watch(getKickstarterCampaignUseCaseProvider)();
  } on Object {
    return const KickstarterCampaign(status: .prelaunch);
  }
}

@riverpod
Future<List<AdminCreator>> adminKickstarterCreators(
  Ref ref, {
  CreatorStatus? status,
  String? query,
}) => ref
    .watch(manageKickstarterUseCaseProvider)
    .creators(status: status, query: query);

@riverpod
Future<List<CreatorFunnelRow>> adminKickstarterFunnel(Ref ref) =>
    ref.watch(manageKickstarterUseCaseProvider).funnel();

@riverpod
Future<List<KickstarterTagResult>> adminKickstarterResults(Ref ref) =>
    ref.watch(manageKickstarterUseCaseProvider).results();

@riverpod
Future<CreatorPool> adminKickstarterPool(Ref ref) =>
    ref.watch(manageKickstarterUseCaseProvider).pool();

@riverpod
Future<List<CreatorPayout>> adminKickstarterPayouts(Ref ref) =>
    ref.watch(manageKickstarterUseCaseProvider).payouts();

@riverpod
Future<KickstarterCampaign> adminKickstarterCampaign(Ref ref) =>
    ref.watch(manageKickstarterUseCaseProvider).campaign();

@riverpod
GetKickstarterLandingUseCase getKickstarterLandingUseCase(Ref ref) =>
    GetKickstarterLandingUseCase(
      repository: ref.watch(kickstarterRepositoryProvider),
    );

@riverpod
NotifyAtLaunchUseCase notifyAtLaunchUseCase(Ref ref) {
  final store = ref.watch(kickstarterRefLocalDataSourceProvider);

  return NotifyAtLaunchUseCase(
    repository: ref.watch(kickstarterRepositoryProvider),
    currentRefTag: () => store.current(now: DateTime.now().toUtc()),
  );
}

@riverpod
ConfirmLaunchSubscriptionUseCase confirmLaunchSubscriptionUseCase(Ref ref) =>
    ConfirmLaunchSubscriptionUseCase(
      repository: ref.watch(kickstarterRepositoryProvider),
    );

@riverpod
VoteInKickstarterPollUseCase voteInKickstarterPollUseCase(Ref ref) =>
    VoteInKickstarterPollUseCase(
      repository: ref.watch(kickstarterRepositoryProvider),
    );

@riverpod
GetShareLinkUseCase getShareLinkUseCase(Ref ref) =>
    GetShareLinkUseCase(repository: ref.watch(kickstarterRepositoryProvider));

/// The landing; it re-reads when the signed-in account changes, so a vote
/// already cast shows as the viewer's own.
@riverpod
Future<KickstarterLanding> kickstarterLanding(Ref ref) {
  ref.watch(currentUserProvider);

  return ref.watch(getKickstarterLandingUseCaseProvider)();
}

@riverpod
Future<KickstarterContent> adminKickstarterContent(Ref ref) =>
    ref.watch(manageKickstarterUseCaseProvider).content();

@riverpod
BackerUseCase backerUseCase(Ref ref) =>
    BackerUseCase(repository: ref.watch(kickstarterRepositoryProvider));

/// The signed-in account's backer status.
@riverpod
Future<MyBacker> myBacker(Ref ref) => ref.watch(backerUseCaseProvider).mine();

/// One page of the public backers wall.
@riverpod
Future<BackerWall> backersWall(Ref ref, {int page = 0, String? query}) =>
    ref.watch(backerUseCaseProvider).wall(page: page, query: query);

@riverpod
Future<List<AdminBacker>> adminKickstarterBackers(Ref ref) =>
    ref.watch(manageKickstarterUseCaseProvider).backers();

@riverpod
Future<List<BackerBadgeTierEntry>> adminKickstarterBadgeTiers(Ref ref) =>
    ref.watch(manageKickstarterUseCaseProvider).badgeTiers();

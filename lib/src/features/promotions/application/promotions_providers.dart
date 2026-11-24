import 'dart:math';

import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/promotions/data/api/promotions_admin_api.dart';
import 'package:playchess2earn/src/features/promotions/data/api/promotions_api.dart';
import 'package:playchess2earn/src/features/promotions/data/repositories/promotions_admin_repository_impl.dart';
import 'package:playchess2earn/src/features/promotions/data/repositories/promotions_repository_impl.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/repositories/promotions_admin_repository.dart';
import 'package:playchess2earn/src/features/promotions/domain/repositories/promotions_repository.dart';
import 'package:playchess2earn/src/features/promotions/domain/usecases/promotion_admin_use_cases.dart';
import 'package:playchess2earn/src/features/promotions/domain/usecases/promotion_use_cases.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'promotions_providers.g.dart';

/// The reads are public, but a signed-in caller's token is what adds their
/// progress — so every call goes through the authorized client, which sends
/// no token for a guest.
@riverpod
PromotionsRepository promotionsRepository(Ref ref) => PromotionsRepositoryImpl(
  api: PromotionsApi(
    ref.watch(authorizedDioProvider),
    baseUrl: AppConfig.baseurl,
  ),
);

@riverpod
PromotionsAdminRepository promotionsAdminRepository(Ref ref) =>
    PromotionsAdminRepositoryImpl(
      api: PromotionsAdminApi(
        ref.watch(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

@riverpod
GetLivePromotionsUseCase getLivePromotionsUseCase(Ref ref) =>
    GetLivePromotionsUseCase(
      repository: ref.watch(promotionsRepositoryProvider),
    );

@riverpod
GetPromotionUseCase getPromotionUseCase(Ref ref) =>
    GetPromotionUseCase(repository: ref.watch(promotionsRepositoryProvider));

@riverpod
StartPromotionAttemptUseCase startPromotionAttemptUseCase(Ref ref) =>
    StartPromotionAttemptUseCase(
      repository: ref.watch(promotionsRepositoryProvider),
    );

@riverpod
TakePromotionStepUseCase takePromotionStepUseCase(Ref ref) =>
    TakePromotionStepUseCase(
      repository: ref.watch(promotionsRepositoryProvider),
    );

@riverpod
ListAdminPromotionsUseCase listAdminPromotionsUseCase(Ref ref) =>
    ListAdminPromotionsUseCase(
      repository: ref.watch(promotionsAdminRepositoryProvider),
    );

@riverpod
GetAdminPromotionUseCase getAdminPromotionUseCase(Ref ref) =>
    GetAdminPromotionUseCase(
      repository: ref.watch(promotionsAdminRepositoryProvider),
    );

@riverpod
SavePromotionDraftUseCase savePromotionDraftUseCase(Ref ref) =>
    SavePromotionDraftUseCase(
      repository: ref.watch(promotionsAdminRepositoryProvider),
    );

@riverpod
ActivatePromotionUseCase activatePromotionUseCase(Ref ref) =>
    ActivatePromotionUseCase(
      repository: ref.watch(promotionsAdminRepositoryProvider),
    );

@riverpod
ClosePromotionUseCase closePromotionUseCase(Ref ref) => ClosePromotionUseCase(
  repository: ref.watch(promotionsAdminRepositoryProvider),
);

@riverpod
GetPromotionStatsUseCase getPromotionStatsUseCase(Ref ref) =>
    GetPromotionStatsUseCase(
      repository: ref.watch(promotionsAdminRepositoryProvider),
    );

/// The live campaigns, with the caller's progress when signed in.
///
/// Never an error: before the back ships the engine the endpoint is a 404,
/// and the list, the lobby teaser and the nav all read that as "nothing is
/// running" rather than as a broken page. Read again when the session
/// changes, since a guest's list carries no progress.
@riverpod
Future<List<PromotionSummary>> livePromotions(Ref ref) async {
  ref.watch(currentUserProvider);

  try {
    return await ref.watch(getLivePromotionsUseCaseProvider).call();
  } on Object {
    return const [];
  }
}

/// Retries only a call that may go through the second time: a refusal or a
/// missing campaign is the server's answer, not a hiccup.
Duration? promotionRetry(int retryCount, Object error) {
  if (error is PromotionException && error.refusal != .failed) return null;

  if (error is PromotionAdminException) return null;

  return retryCount >= 3 ? null : Duration(milliseconds: 400 << retryCount);
}

/// One published campaign's page.
@Riverpod(retry: promotionRetry)
Future<PromotionDetail> promotionDetail(Ref ref, int campaignId) {
  ref.watch(currentUserProvider);

  return ref.watch(getPromotionUseCaseProvider).call(campaignId);
}

/// Every campaign, for the admin page.
@Riverpod(retry: promotionRetry)
Future<List<AdminPromotionCampaign>> adminPromotions(Ref ref) =>
    ref.watch(listAdminPromotionsUseCaseProvider).call();

@Riverpod(retry: promotionRetry)
Future<AdminPromotionCampaign> adminPromotion(Ref ref, int campaignId) =>
    ref.watch(getAdminPromotionUseCaseProvider).call(campaignId);

@Riverpod(retry: promotionRetry)
Future<PromotionStats> adminPromotionStats(Ref ref, int campaignId) =>
    ref.watch(getPromotionStatsUseCaseProvider).call(campaignId);

/// Makes the client's own keys for a start and a step: the server hands the
/// same answer back for a key it has seen, so a retry after a lost answer is
/// the same attempt or step rather than a second one. A provider so a test
/// can make them predictable.
@riverpod
String Function() promotionClientKeys(Ref ref) => newPromotionClientKey;

/// 32 hex digits from a secure source, well inside the 64 the server takes.
String newPromotionClientKey() {
  final random = Random.secure();

  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

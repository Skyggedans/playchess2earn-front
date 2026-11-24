import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/repositories/promotions_repository.dart';

class GetLivePromotionsUseCase {
  const GetLivePromotionsUseCase({required this._repository});

  final PromotionsRepository _repository;

  Future<List<PromotionSummary>> call() => _repository.getLive();
}

class GetPromotionUseCase {
  const GetPromotionUseCase({required this._repository});

  final PromotionsRepository _repository;

  Future<PromotionDetail> call(int campaignId) =>
      _repository.getDetail(campaignId);
}

class StartPromotionAttemptUseCase {
  const StartPromotionAttemptUseCase({required this._repository});

  final PromotionsRepository _repository;

  Future<PromotionAttempt> call(
    int campaignId, {
    required String clientAttemptId,
  }) => _repository.startAttempt(campaignId, clientAttemptId: clientAttemptId);
}

class GetPromotionAttemptUseCase {
  const GetPromotionAttemptUseCase({required this._repository});

  final PromotionsRepository _repository;

  Future<PromotionAttempt> call(int campaignId, int attemptId) =>
      _repository.getAttempt(campaignId, attemptId);
}

class TakePromotionStepUseCase {
  const TakePromotionStepUseCase({required this._repository});

  final PromotionsRepository _repository;

  Future<PromotionStepResult> call(
    int campaignId,
    int attemptId, {
    required String clientStepId,
  }) => _repository.step(campaignId, attemptId, clientStepId: clientStepId);
}

import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';

/// The player side of the promotions engine (EG-815). Every call that the
/// server refuses throws a [PromotionException].
abstract interface class PromotionsRepository {
  /// The live campaigns, with the caller's progress when signed in.
  Future<List<PromotionSummary>> getLive();

  Future<PromotionDetail> getDetail(int campaignId);

  /// Starts (or resumes) an attempt; repeating [clientAttemptId] returns the
  /// same attempt and spends nothing.
  Future<PromotionAttempt> startAttempt(
    int campaignId, {
    required String clientAttemptId,
  });

  Future<PromotionAttempt> getAttempt(int campaignId, int attemptId);

  /// Takes one step; repeating [clientStepId] returns what the first request
  /// drew and rolls nothing.
  Future<PromotionStepResult> step(
    int campaignId,
    int attemptId, {
    required String clientStepId,
  });
}

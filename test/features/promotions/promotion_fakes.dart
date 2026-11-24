import 'dart:collection';

import 'package:playchess2earn/src/features/promotions/data/mappers/promotion_mapper.dart';
import 'package:playchess2earn/src/features/promotions/data/models/promotion_models.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/repositories/promotions_admin_repository.dart';
import 'package:playchess2earn/src/features/promotions/domain/repositories/promotions_repository.dart';

/// Epoch milliseconds for [at], as the back sends a time.
int ms(DateTime at) => at.millisecondsSinceEpoch;

/// The progress a signed-in player of the "50 games in a week" example holds
/// after 32 counted games — not yet eligible.
Map<String, dynamic> progressJson({
  int counted = 32,
  bool isEligible = false,
  int pawnsAvailable = 0,
  bool canStart = false,
  int attemptsToday = 0,
  int? openAttemptId,
}) => {
  'counted': counted,
  'required': 50,
  'distinctOpponents': 7,
  'requiredDistinctOpponents': 10,
  'eligible': isEligible,
  'excluded': {'TOO_SHORT': 3, 'SERVICE_OPPONENT': 1, 'SOMETHING_NEW': 2},
  'pawnsEarned': pawnsAvailable,
  'pawnsUsed': 0,
  'pawnsAvailable': pawnsAvailable,
  'attemptsToday': attemptsToday,
  'dailyCap': 3,
  'gamesToNextPawn': isEligible ? 10 : null,
  'canStart': canStart,
  'openAttemptId': openAttemptId,
};

final startsAt = DateTime.utc(2026, 11, 23);
final endsAt = DateTime.now().toUtc().add(const Duration(days: 3, hours: 4));

/// `GET /promotions/{id}` for the documentation's example campaign.
Map<String, dynamic> detailJson({
  Map<String, dynamic>? progress,
  bool isLive = true,
  List<Map<String, dynamic>>? winners,
}) => {
  'id': 1,
  'name': 'Pawn Promotion week',
  'description': 'Finish 50 rated games this week and push your pawn.',
  'artUrl': null,
  'mechanic': 'PAWN_PROMOTION',
  'status': 'ACTIVE',
  'startsAt': ms(startsAt),
  'endsAt': ms(endsAt),
  'live': isLive,
  'wageringMultiplier': 5,
  'bonusExpiryDays': 30,
  'prizes': [
    {'tier': 'GIFT', 'kind': 'CASH', 'amountUsd': 0.25, 'fallbackCredits': 1},
    {'tier': 'KNIGHT', 'kind': 'CASH', 'amountUsd': 1.0, 'fallbackCredits': 1},
    {'tier': 'QUEEN', 'kind': 'CASH', 'amountUsd': 25.0, 'fallbackCredits': 5},
    {'tier': 'KING', 'kind': 'CASH', 'amountUsd': 500.0, 'fallbackCredits': 20},
  ],
  'odds': {
    'steps': [
      for (final (index, capture) in [0.1, 0.15, 0.2, 0.25, 0.3, 0.35].indexed)
        {
          'fromRank': index + 2,
          'capture': capture,
          'gift': 0.1,
          'advance': 0.9 - capture,
          'reach': 1.0 - index * 0.1,
        },
    ],
    'promotion': 0.2088,
    'tiers': [
      {
        'tier': 'KNIGHT',
        'kind': 'CASH',
        'amountUsd': 1.0,
        'fallbackCredits': 1,
        'probability': 0.12528,
      },
      {
        'tier': 'QUEEN',
        'kind': 'CASH',
        'amountUsd': 25.0,
        'fallbackCredits': 5,
        'probability': 0.0081432,
      },
      {
        'tier': 'KING',
        'kind': 'CASH',
        'amountUsd': 500.0,
        'fallbackCredits': 20,
        'probability': 0.0002088,
      },
    ],
    'expectedGifts': 0.41,
    'expectedCashUsd': 0.4521,
  },
  'winners':
      winners ??
      [
        {
          'nickname': 'Mo***v',
          'masked': true,
          'tier': 'QUEEN',
          'amountUsd': 25.0,
          'credits': null,
          'wonAt': ms(DateTime.utc(2026, 11, 24, 9)),
        },
        {
          'nickname': 'winged004',
          'masked': false,
          'tier': 'KING',
          'amountUsd': 0,
          'credits': 20,
          'wonAt': ms(DateTime.utc(2026, 11, 24, 8)),
        },
      ],
  'progress': progress,
};

PromotionDetail detail({
  Map<String, dynamic>? progress,
  bool isLive = true,
  List<Map<String, dynamic>>? winners,
}) => promotionDetailToEntity(
  PromotionDetailModel.fromJson(
    detailJson(progress: progress, isLive: isLive, winners: winners),
  ),
);

PromotionSummary summary({Map<String, dynamic>? progress}) {
  final json = detailJson(progress: progress);

  return promotionSummaryToEntity(PromotionSummaryModel.fromJson(json));
}

/// An attempt in its `status` at `rank`, holding [prizes].
Map<String, dynamic> attemptJson({
  String status = 'IN_PROGRESS',
  int rank = 2,
  String? promotedTier,
  List<Map<String, dynamic>> prizes = const [],
}) => {
  'id': 41,
  'campaignId': 1,
  'clientAttemptId': 'attempt-key',
  'status': status,
  'rank': rank,
  'promotedTier': promotedTier,
  'startedAt': ms(DateTime.utc(2026, 11, 24, 10)),
  'finishedAt': status == 'IN_PROGRESS'
      ? null
      : ms(DateTime.utc(2026, 11, 24, 10, 5)),
  'steps': <Map<String, dynamic>>[],
  'prizes': prizes,
};

Map<String, dynamic> giftPrize({String kind = 'CASH'}) => {
  'tier': 'GIFT',
  'kind': kind,
  'amountUsd': kind == 'CASH' ? 0.25 : 0,
  'credits': kind == 'AI_CREDITS' ? 1 : null,
  'fallbackReason': kind == 'CASH' ? null : 'BUDGET_EXHAUSTED',
  'bonusGrantId': kind == 'CASH' ? 9 : null,
};

PromotionAttempt attempt({
  String status = 'IN_PROGRESS',
  int rank = 2,
  String? promotedTier,
  List<Map<String, dynamic>> prizes = const [],
}) => promotionAttemptToEntity(
  PromotionAttemptModel.fromJson(
    attemptJson(
      status: status,
      rank: rank,
      promotedTier: promotedTier,
      prizes: prizes,
    ),
  ),
);

/// One step's answer: from [fromRank] with [outcome], the attempt then in
/// [status], having paid [prizes] on this step.
PromotionStepResult stepResult({
  required int fromRank,
  String outcome = 'ADVANCE',
  String status = 'IN_PROGRESS',
  String? promotedTier,
  List<Map<String, dynamic>> prizes = const [],
  List<Map<String, dynamic>>? attemptPrizes,
}) {
  final toRank = outcome == 'CAPTURED' ? fromRank : fromRank + 1;

  return promotionStepResultToEntity(
    PromotionStepResultModel.fromJson({
      'step': {
        'stepNumber': fromRank - 1,
        'fromRank': fromRank,
        'toRank': toRank,
        'outcome': outcome,
        'roll': 4321,
        'promotedTier': promotedTier,
      },
      'prizes': prizes,
      'attempt': attemptJson(
        status: status,
        rank: toRank,
        promotedTier: promotedTier,
        prizes: attemptPrizes ?? prizes,
      ),
    }),
  );
}

/// A promotions repository that answers from queues and records every key
/// it was sent. A queued [Exception] is thrown in its turn.
class FakePromotionsRepository implements PromotionsRepository {
  FakePromotionsRepository({
    List<PromotionSummary>? live,
    this._detail,
    this.detailError,
  }) : live = live ?? [];

  final List<PromotionSummary> live;
  final PromotionDetail? _detail;
  final Object? detailError;

  final Queue<Object> starts = Queue();
  final Queue<Object> steps = Queue();

  final List<String> attemptKeys = [];
  final List<String> stepKeys = [];

  int detailReads = 0;

  @override
  Future<List<PromotionSummary>> getLive() async => live;

  @override
  Future<PromotionDetail> getDetail(int campaignId) async {
    detailReads++;

    if (detailError case final error?) throw error;

    return _detail!;
  }

  @override
  Future<PromotionAttempt> startAttempt(
    int campaignId, {
    required String clientAttemptId,
  }) async {
    attemptKeys.add(clientAttemptId);

    final next = starts.removeFirst();

    if (next is Exception) throw next;

    return next as PromotionAttempt;
  }

  @override
  Future<PromotionAttempt> getAttempt(int campaignId, int attemptId) =>
      throw UnimplementedError();

  @override
  Future<PromotionStepResult> step(
    int campaignId,
    int attemptId, {
    required String clientStepId,
  }) async {
    stepKeys.add(clientStepId);

    final next = steps.removeFirst();

    if (next is Exception) throw next;

    return next as PromotionStepResult;
  }
}

/// An admin repository that keeps what it was asked to save.
class FakePromotionsAdminRepository implements PromotionsAdminRepository {
  FakePromotionsAdminRepository({this.campaigns = const [], this.saveError});

  final List<AdminPromotionCampaign> campaigns;
  final PromotionAdminException? saveError;

  final List<PromotionCampaignDraft> saved = [];
  final List<int> activated = [];

  @override
  Future<List<AdminPromotionCampaign>> list() async => campaigns;

  @override
  Future<AdminPromotionCampaign> get(int campaignId) async =>
      campaigns.firstWhere((campaign) => campaign.id == campaignId);

  @override
  Future<AdminPromotionCampaign> create(PromotionCampaignDraft draft) async {
    if (saveError case final error?) throw error;

    saved.add(draft);

    return campaigns.first;
  }

  @override
  Future<AdminPromotionCampaign> update(
    int campaignId,
    PromotionCampaignDraft draft,
  ) => create(draft);

  @override
  Future<AdminPromotionCampaign> activate(int campaignId) async {
    activated.add(campaignId);

    return campaigns.first;
  }

  @override
  Future<AdminPromotionCampaign> close(int campaignId) async => campaigns.first;

  @override
  Future<PromotionStats> stats(int campaignId) async => const PromotionStats(
    campaignId: 1,
    status: .active,
    budgetUsd: 1500,
    budgetUsedUsd: 31,
    budgetLeftUsd: 1469,
    participants: 12,
    attemptsStarted: 30,
    attemptsInProgress: 2,
    attemptsCaptured: 22,
    attemptsPromoted: 6,
    tiers: [
      PromotionTierStats(
        tier: .queen,
        configuredKind: .cash,
        issueCap: 20,
        issuedCash: 1,
        issuedTrophy: 0,
        issuedCredits: 0,
        fallbacks: 0,
        paidUsd: 25,
        creditsGranted: 0,
      ),
    ],
  );
}

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/promotions/data/mappers/promotion_mapper.dart';
import 'package:playchess2earn/src/features/promotions/data/models/admin_promotion_models.dart';
import 'package:playchess2earn/src/features/promotions/data/repositories/promotions_repository_impl.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';
import 'package:playchess2earn/src/features/promotions/presentation/campaign_form.dart';

import 'promotion_fakes.dart';

DioException _refusal(int status, [String? code]) {
  final options = RequestOptions(path: '/promotions/1/attempts');

  return DioException(
    requestOptions: options,
    response: Response(
      requestOptions: options,
      statusCode: status,
      data: {'code': status, 'message': 'refused', 'error': ?code},
    ),
  );
}

void main() {
  group('the promotions wire (EG-815)', () {
    test('a campaign page reads its odds, prizes, winners and progress', () {
      final page = detail(progress: progressJson());

      expect(page.id, 1);
      expect(page.status, PromotionCampaignStatus.active);
      expect(page.mechanic, PromotionMechanic.pawnPromotion);
      expect(page.isLive, isTrue);
      expect(page.endsAt.isUtc, isTrue);
      expect(page.startsAt, startsAt);
      expect(page.wageringMultiplier, 5);
      expect(page.bonusExpiryDays, 30);
      expect(page.prizes.map((line) => line.tier), [
        PrizeTier.gift,
        PrizeTier.knight,
        PrizeTier.queen,
        PrizeTier.king,
      ]);
      expect(page.odds.steps, hasLength(6));
      expect(page.odds.steps.first.fromRank, 2);
      expect(page.odds.tiers.last.tier, PrizeTier.king);
      expect(page.odds.tiers.last.probability, closeTo(0.0002088, 1e-12));
      expect(page.winners.first.isMasked, isTrue);
      expect(page.winners.first.nickname, 'Mo***v');
      expect(page.winners.last.credits, 20);

      final progress = page.progress!;

      expect(progress.counted, 32);
      expect(progress.requiredGames, 50);
      expect(progress.isEligible, isFalse);
      expect(progress.countedShare, closeTo(0.64, 1e-9));
      expect(progress.excluded, {
        PromotionExclusionReason.tooShort: 3,
        PromotionExclusionReason.serviceOpponent: 1,
        // A reason this build cannot name is counted, not dropped.
        PromotionExclusionReason.unknown: 2,
      });
      expect(progress.excludedTotal, 6);
      expect(progress.dailyCap, 3);
    });

    test('a guest page has no progress', () {
      expect(detail().progress, isNull);
      expect(summary().progress, isNull);
    });

    test('a step result reads its outcome, prizes and the attempt', () {
      final result = stepResult(
        fromRank: 7,
        status: 'PROMOTED',
        promotedTier: 'QUEEN',
        prizes: [
          {
            'tier': 'QUEEN',
            'kind': 'AI_CREDITS',
            'amountUsd': 0,
            'credits': 5,
            'fallbackReason': 'TIER_CAP',
            'bonusGrantId': null,
          },
        ],
      );

      expect(result.step.fromRank, 7);
      expect(result.step.toRank, 8);
      expect(result.step.outcome, PromotionStepOutcome.advance);
      expect(result.step.promotedTier, PrizeTier.queen);
      expect(result.prizes.single.kind, PrizeKind.aiCredits);
      expect(result.prizes.single.credits, 5);
      expect(result.prizes.single.fallbackReason, PrizeFallbackReason.tierCap);
      expect(result.attempt.status, PromotionAttemptStatus.promoted);
      expect(result.attempt.status.isFinished, isTrue);
    });

    test('an unknown tier or status degrades instead of failing', () {
      final odd = attempt(status: 'PAUSED', promotedTier: 'EMPEROR');

      expect(odd.status, PromotionAttemptStatus.unknown);
      expect(odd.promotedTier, PrizeTier.unknown);
    });
  });

  group('refusals read by their code first', () {
    final cases = <(DioException, PromotionRefusal)>[
      (_refusal(409, 'PROMO_NOT_LIVE'), .notLive),
      (_refusal(409, 'PROMO_NOT_ELIGIBLE'), .notEligible),
      (_refusal(409, 'PROMO_NO_PAWNS'), .noPawns),
      (_refusal(409, 'PROMO_DAILY_CAP'), .dailyCap),
      (_refusal(403, 'PROMO_REGION_EXCLUDED'), .regionExcluded),
      (_refusal(409, 'PROMO_ATTEMPT_FINISHED'), .attemptFinished),
      (_refusal(423, 'RG_TIMEOUT_ACTIVE'), .timeout),
      (_refusal(423, 'RG_SELF_EXCLUDED'), .selfExcluded),
      (_refusal(403, 'GEO_BLOCKED'), .geoBlocked),
      (_refusal(403, 'GEO_FREE_PLAY_ONLY'), .geoFreePlayOnly),
      (_refusal(423), .accountLocked),
      (_refusal(403), .forbidden),
      (_refusal(401), .signInRequired),
      (_refusal(404), .notFound),
      (_refusal(500), .failed),
      (
        DioException.connectionError(
          requestOptions: RequestOptions(path: '/promotions'),
          reason: 'offline',
        ),
        .failed,
      ),
    ];

    for (final (error, refusal) in cases) {
      test('${error.response?.statusCode} ${error.response?.data} → '
          '${refusal.name}', () {
        expect(PromotionsRepositoryImpl.refusalOf(error), refusal);
      });
    }
  });

  group('the admin wire', () {
    test('a draft is sent in the back\'s own words, in cents and codes', () {
      final draft = CampaignFormInputs.defaults(DateTime.utc(2026, 11, 24, 10))
          .copyWith(
            name: '  Pawn Promotion week ',
            budgetUsd: 1500.004,
            artUrl: '   ',
            allowedCountries: [' de', 'fr '],
            blockedCountries: ['gb'],
            eligibility: const PromotionEligibilityRule(
              minGames: 50,
              gameKind: .rated,
              minMoves: 10,
              minDistinctOpponents: 10,
              isLinkedOpponentsExcluded: false,
            ),
            attempts: const PromotionAttemptsRule(
              pawnsOnEligibility: 3,
              extraPawns: 1,
              extraEveryGames: 10,
              dailyCap: 3,
            ),
          );

      final body = promotionDraftToRequest(draft).toJson();

      expect(body['name'], 'Pawn Promotion week');
      expect(body['artUrl'], isNull);
      expect(body['startsAt'], ms(DateTime.utc(2026, 11, 24, 11)));
      expect(body['endsAt'], ms(DateTime.utc(2026, 12, 1, 11)));
      expect(body['mechanic'], 'PAWN_PROMOTION');
      expect(body['payoutType'], 'BONUS');
      expect(body['budgetUsd'], 1500.0);
      expect(body['wageringMultiplier'], 5);
      expect(body['bonusExpiryDays'], 30);
      expect(body['allowedCountries'], ['DE', 'FR']);
      expect(body['blockedCountries'], ['GB']);
      expect(body['eligibility'], {
        'minGames': 50,
        'gameKind': 'RATED',
        'minMoves': 10,
        'minDistinctOpponents': 10,
        'excludeServiceOpponents': true,
        'excludeLinkedOpponents': false,
      });
      expect(body['attempts'], {
        'pawnsOnEligibility': 3,
        'extraPawns': 1,
        'extraEveryGames': 10,
        'dailyCap': 3,
        'campaignCap': null,
      });

      final prizes = (body['prizes'] as List<Object?>)
          .cast<Map<String, Object?>>();

      expect(prizes.first, {
        'tier': 'GIFT',
        'kind': 'CASH',
        'amountUsd': 0.25,
        'issueCap': null,
        'fallbackCredits': 1,
      });
      expect(prizes.last['tier'], 'KING');
      expect(prizes.last['issueCap'], 1);

      final pawn = body['pawnPromotion'] as Map<String, Object?>;

      expect((pawn['steps'] as List<Object?>).first, {
        'captureBps': 1000,
        'giftBps': 1500,
      });
      expect(pawn['promotionWeights'], {
        'KNIGHT': 600,
        'BISHOP': 250,
        'ROOK': 110,
        'QUEEN': 39,
        'KING': 1,
      });
    });

    test('a trophy line sends no amount', () {
      final draft = CampaignFormInputs.defaults(DateTime.utc(2026)).copyWith(
        prizes: const [
          PromotionTierPrize(tier: .king, kind: .trophy, amountUsd: 500),
        ],
      );

      final prize =
          (promotionDraftToRequest(draft).toJson()['prizes'] as List<Object?>)
                  .single
              as Map<String, Object?>;

      expect(prize['kind'], 'TROPHY');
      expect(prize['amountUsd'], isNull);
    });

    test('an admin campaign reads its rule blocks and its odds', () {
      final campaign = adminPromotionToEntity(
        AdminPromotionCampaignModel.fromJson({
          ...detailJson(),
          'status': 'DRAFT',
          'eligibility': {'minGames': 50, 'gameKind': 'STAKED'},
          'attempts': {'pawnsOnEligibility': 3, 'dailyCap': 3},
          'prizes': [
            {'tier': 'KING', 'kind': 'TROPHY'},
          ],
          'pawnPromotion': {
            'steps': [
              {'captureBps': 1000, 'giftBps': 0},
            ],
            'promotionWeights': {'KING': 1, 'GIFT': 5},
          },
          'budgetUsd': 0,
          'budgetUsedUsd': 0,
          'payoutType': 'BONUS',
          'allowedCountries': <String>[],
          'blockedCountries': ['GB'],
          'activatedAt': null,
          'closedAt': null,
        }),
      );

      expect(campaign.status, PromotionCampaignStatus.draft);
      expect(campaign.eligibility.gameKind, PromotionGameKind.staked);
      expect(campaign.eligibility.isServiceOpponentsExcluded, isTrue);
      expect(campaign.attempts.dailyCap, 3);
      expect(campaign.prizes.single.kind, PrizeKind.trophy);
      // Weights name pieces only; a gift weight is not a piece.
      expect(campaign.pawnPromotion.promotionWeights, {PrizeTier.king: 1});
      expect(campaign.blockedCountries, ['GB']);
      expect(campaign.draft.name, 'Pawn Promotion week');
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/promotions/domain/campaign_validation.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';
import 'package:playchess2earn/src/features/promotions/presentation/campaign_form.dart';

/// The admin form refuses what the back would (EG-815) — the same rules as
/// `PromotionAdminService.validate` and the rule blocks' `validate()`.
void main() {
  final valid = CampaignFormInputs.defaults(
    DateTime.utc(2026, 11, 24),
  ).copyWith(name: 'Pawn Promotion week');

  Set<(CampaignField, CampaignRule)> rules(PromotionCampaignDraft draft) =>
      validateCampaignDraft(
        draft,
      ).map((issue) => (issue.field, issue.rule)).toSet();

  test('the documented example campaign is valid', () {
    expect(validateCampaignDraft(valid), isEmpty);
  });

  test('the basics: a name, lengths and an end after the start', () {
    expect(rules(valid.copyWith(name: '  ')), {
      (CampaignField.name, CampaignRule.required),
    });
    expect(rules(valid.copyWith(name: 'x' * 121)), {
      (CampaignField.name, CampaignRule.tooLong),
    });
    expect(rules(valid.copyWith(description: 'x' * 5001)), {
      (CampaignField.description, CampaignRule.tooLong),
    });
    expect(rules(valid.copyWith(endsAt: valid.startsAt)), {
      (CampaignField.period, CampaignRule.endBeforeStart),
    });
  });

  test('eligibility ranges', () {
    expect(
      rules(
        valid.copyWith(
          eligibility: const PromotionEligibilityRule(minGames: 0),
        ),
      ),
      contains((CampaignField.minGames, CampaignRule.outOfRange)),
    );
    expect(
      rules(
        valid.copyWith(
          eligibility: const PromotionEligibilityRule(
            minGames: 10,
            minMoves: 201,
          ),
        ),
      ),
      {(CampaignField.minMoves, CampaignRule.outOfRange)},
    );
    expect(
      rules(
        valid.copyWith(
          eligibility: const PromotionEligibilityRule(
            minGames: 10,
            minDistinctOpponents: 11,
          ),
        ),
      ),
      {(CampaignField.minDistinctOpponents, CampaignRule.outOfRange)},
    );
  });

  test('attempts: extra pawns need a game count, caps start at one', () {
    expect(
      rules(
        valid.copyWith(
          attempts: const PromotionAttemptsRule(
            pawnsOnEligibility: 1,
            extraPawns: 2,
          ),
        ),
      ),
      {(CampaignField.extraEveryGames, CampaignRule.needsEveryGames)},
    );
    expect(
      rules(
        valid.copyWith(
          attempts: const PromotionAttemptsRule(
            pawnsOnEligibility: 0,
            dailyCap: 0,
            campaignCap: 0,
          ),
        ),
      ),
      {
        (CampaignField.pawnsOnEligibility, CampaignRule.outOfRange),
        (CampaignField.dailyCap, CampaignRule.outOfRange),
        (CampaignField.campaignCap, CampaignRule.outOfRange),
      },
    );
  });

  test('prizes: cash needs whole cents, credits 1..1000, budget for cash', () {
    final issues = validateCampaignDraft(
      valid.copyWith(
        prizes: [
          const PromotionTierPrize(tier: .gift, kind: .cash, amountUsd: 0.255),
          const PromotionTierPrize(tier: .knight, kind: .cash),
          const PromotionTierPrize(
            tier: .bishop,
            kind: .cash,
            amountUsd: 2,
            fallbackCredits: 1001,
          ),
          ...valid.prizes.skip(3),
        ],
        budgetUsd: 0,
      ),
    );

    expect(
      issues,
      containsAll([
        const CampaignIssue(.prizeAmount, .wholeCents, tier: .gift),
        const CampaignIssue(.prizeAmount, .cashNeedsAmount, tier: .knight),
        const CampaignIssue(.fallbackCredits, .outOfRange, tier: .bishop),
        const CampaignIssue(.budget, .budgetRequired),
      ]),
    );
  });

  test('odds: capture and gift fit in 100%, weights name listed pieces', () {
    final issues = validateCampaignDraft(
      valid.copyWith(
        prizes: valid.prizes
            .where((prize) => prize.tier != .gift && prize.tier != .king)
            .toList(),
        pawnPromotion: PawnPromotionConfig(
          steps: [
            const PromotionStepBps(captureBps: 9000, giftBps: 2000),
            ...valid.pawnPromotion.steps.skip(1),
          ],
          promotionWeights: valid.pawnPromotion.promotionWeights,
        ),
      ),
    );

    expect(
      issues,
      containsAll([
        const CampaignIssue(.stepOdds, .stepOddsOverTotal, step: 1),
        const CampaignIssue(.weights, .pieceWithoutPrize, tier: .king),
        const CampaignIssue(.stepOdds, .giftWithoutLine),
      ]),
    );

    expect(
      rules(
        valid.copyWith(
          pawnPromotion: PawnPromotionConfig(
            steps: valid.pawnPromotion.steps,
            promotionWeights: const {PrizeTier.knight: 0},
          ),
        ),
      ),
      {(CampaignField.weights, CampaignRule.weightsAllZero)},
    );
  });

  test('money and regions', () {
    expect(rules(valid.copyWith(wageringMultiplier: 101, bonusExpiryDays: 0)), {
      (CampaignField.wageringMultiplier, CampaignRule.outOfRange),
      (CampaignField.bonusExpiryDays, CampaignRule.outOfRange),
    });
    expect(
      validateCampaignDraft(valid.copyWith(blockedCountries: ['GBR', 'D1'])),
      [
        const CampaignIssue(.countries, .invalidCountry, value: 'GBR'),
        const CampaignIssue(.countries, .invalidCountry, value: 'D1'),
      ],
    );
  });

  group('the form inputs', () {
    test('round-trip a draft through the text the admin edits', () {
      final inputs = CampaignFormInputs.fromDraft(valid);

      addTearDown(inputs.dispose);

      expect(inputs.startsAt.text, '2026-11-24 01:00');
      expect(inputs.captures.first.text, '10');
      expect(inputs.gifts.first.text, '15');
      expect(inputs.budget.text, '1500.00');

      final result = inputs.read();

      expect(result.issues, isEmpty);
      expect(result.badNumbers, isEmpty);
      expect(result.draft, valid);
    });

    test('a typo is a bad number, and nothing is drafted', () {
      final inputs = CampaignFormInputs.fromDraft(valid);

      addTearDown(inputs.dispose);

      inputs
        ..minGames.text = 'fifty'
        ..startsAt.text = '2026-02-31 10:00'
        ..captures[2].text = '12,5';

      final result = inputs.read();

      expect(result.draft, isNull);
      expect(result.badNumbers, {'minGames', 'startsAt'});
    });

    test('percentages become basis points; empty caps are none', () {
      final inputs = CampaignFormInputs.fromDraft(valid);

      addTearDown(inputs.dispose);

      inputs
        ..captures[0].text = '12.5'
        ..dailyCap.text = ''
        ..prizes.first.isIncluded.value = false
        ..gifts.forEach((gift) => gift.text = '0');

      final draft = inputs.read().draft!;

      expect(draft.pawnPromotion.steps.first.captureBps, 1250);
      expect(draft.attempts.dailyCap, isNull);
      expect(
        draft.prizes.map((prize) => prize.tier),
        isNot(contains(PrizeTier.gift)),
      );
    });
  });
}

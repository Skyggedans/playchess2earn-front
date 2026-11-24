import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';

/// The field of the campaign form an issue is about.
enum CampaignField {
  name,
  description,
  artUrl,
  period,
  minGames,
  minMoves,
  minDistinctOpponents,
  pawnsOnEligibility,
  extraPawns,
  extraEveryGames,
  dailyCap,
  campaignCap,
  prizeAmount,
  issueCap,
  fallbackCredits,
  stepOdds,
  weights,
  budget,
  wageringMultiplier,
  bonusExpiryDays,
  countries,
}

/// The rule a field broke — the same rules `PromotionAdminService` and the
/// rule blocks check on the back, so the form refuses what the server would.
enum CampaignRule {
  required,
  tooLong,
  outOfRange,
  endBeforeStart,
  needsEveryGames,
  cashNeedsAmount,
  wholeCents,
  stepOddsOverTotal,
  weightsAllZero,
  pieceWithoutPrize,
  giftWithoutLine,
  budgetRequired,
  invalidCountry,
}

@immutable
class CampaignIssue {
  const CampaignIssue(
    this.field,
    this.rule, {
    this.min,
    this.max,
    this.tier,
    this.step,
    this.value,
  });

  final CampaignField field;
  final CampaignRule rule;
  final int? min;
  final int? max;

  /// The prize line or weight the issue is on.
  final PrizeTier? tier;

  /// The step (1..6) the issue is on.
  final int? step;

  /// The offending text, for a country code.
  final String? value;

  @override
  bool operator ==(Object other) =>
      other is CampaignIssue &&
      other.field == field &&
      other.rule == rule &&
      other.tier == tier &&
      other.step == step &&
      other.value == value;

  @override
  int get hashCode => Object.hash(field, rule, tier, step, value);

  @override
  String toString() => 'CampaignIssue(${field.name}, ${rule.name})';
}

const _bps = 10000;
const _maxGames = 10000;
const _maxMoves = 200;
const _maxPawns = 1000;
const _maxCredits = 1000;
const _maxWagering = 100;
const _maxExpiryDays = 365;

/// Every rule [draft] breaks; empty when the server would accept it.
List<CampaignIssue> validateCampaignDraft(PromotionCampaignDraft draft) {
  final issues = <CampaignIssue>[];

  void range(CampaignField field, int value, int min, int max) {
    if (value < min || value > max) {
      issues.add(CampaignIssue(field, .outOfRange, min: min, max: max));
    }
  }

  if (draft.name.trim().isEmpty) {
    issues.add(const CampaignIssue(.name, .required));
  } else if (draft.name.length > 120) {
    issues.add(const CampaignIssue(.name, .tooLong, max: 120));
  }

  if (draft.description.length > 5000) {
    issues.add(const CampaignIssue(.description, .tooLong, max: 5000));
  }

  if ((draft.artUrl?.length ?? 0) > 1024) {
    issues.add(const CampaignIssue(.artUrl, .tooLong, max: 1024));
  }

  if (!draft.endsAt.isAfter(draft.startsAt)) {
    issues.add(const CampaignIssue(.period, .endBeforeStart));
  }

  final eligibility = draft.eligibility;

  range(.minGames, eligibility.minGames, 1, _maxGames);
  range(.minMoves, eligibility.minMoves, 0, _maxMoves);
  range(
    .minDistinctOpponents,
    eligibility.minDistinctOpponents,
    0,
    eligibility.minGames,
  );

  final attempts = draft.attempts;

  range(.pawnsOnEligibility, attempts.pawnsOnEligibility, 1, _maxPawns);
  range(.extraPawns, attempts.extraPawns, 0, _maxPawns);

  if (attempts.extraEveryGames < 0) {
    issues.add(const CampaignIssue(.extraEveryGames, .outOfRange, min: 0));
  } else if (attempts.extraPawns > 0 && attempts.extraEveryGames == 0) {
    issues.add(const CampaignIssue(.extraEveryGames, .needsEveryGames));
  }

  if ((attempts.dailyCap ?? 1) < 1) {
    issues.add(const CampaignIssue(.dailyCap, .outOfRange, min: 1));
  }

  if ((attempts.campaignCap ?? 1) < 1) {
    issues.add(const CampaignIssue(.campaignCap, .outOfRange, min: 1));
  }

  for (final prize in draft.prizes) {
    if (prize.kind == .cash) {
      final amount = prize.amountUsd;

      if (amount == null || amount <= 0) {
        issues.add(
          CampaignIssue(.prizeAmount, .cashNeedsAmount, tier: prize.tier),
        );
      } else if (!_isWholeCents(amount)) {
        issues.add(CampaignIssue(.prizeAmount, .wholeCents, tier: prize.tier));
      }
    }

    if ((prize.issueCap ?? 0) < 0) {
      issues.add(
        CampaignIssue(.issueCap, .outOfRange, min: 0, tier: prize.tier),
      );
    }

    final credits = prize.fallbackCredits;

    if (credits != null && (credits < 1 || credits > _maxCredits)) {
      issues.add(
        CampaignIssue(
          .fallbackCredits,
          .outOfRange,
          min: 1,
          max: _maxCredits,
          tier: prize.tier,
        ),
      );
    }
  }

  final pawn = draft.pawnPromotion;

  for (final (index, odds) in pawn.steps.indexed) {
    final isOutOfRange =
        odds.captureBps < 0 ||
        odds.captureBps > _bps ||
        odds.giftBps < 0 ||
        odds.giftBps > _bps;

    if (isOutOfRange) {
      issues.add(
        CampaignIssue(
          .stepOdds,
          .outOfRange,
          min: 0,
          max: 100,
          step: index + 1,
        ),
      );
    } else if (odds.captureBps + odds.giftBps > _bps) {
      issues.add(CampaignIssue(.stepOdds, .stepOddsOverTotal, step: index + 1));
    }
  }

  final weights = pawn.promotionWeights;

  if (weights.values.any((weight) => weight < 0)) {
    issues.add(const CampaignIssue(.weights, .outOfRange, min: 0));
  } else if (weights.values.fold(0, (sum, weight) => sum + weight) <= 0) {
    issues.add(const CampaignIssue(.weights, .weightsAllZero));
  }

  final listed = draft.prizes.map((prize) => prize.tier).toSet();

  for (final tier in PrizeTier.pieces) {
    if ((weights[tier] ?? 0) > 0 && !listed.contains(tier)) {
      issues.add(CampaignIssue(.weights, .pieceWithoutPrize, tier: tier));
    }
  }

  if (pawn.steps.any((odds) => odds.giftBps > 0) &&
      !listed.contains(PrizeTier.gift)) {
    issues.add(const CampaignIssue(.stepOdds, .giftWithoutLine));
  }

  if (draft.budgetUsd < 0) {
    issues.add(const CampaignIssue(.budget, .outOfRange, min: 0));
  } else if (!_isWholeCents(draft.budgetUsd)) {
    issues.add(const CampaignIssue(.budget, .wholeCents));
  } else if (draft.prizes.any((prize) => prize.kind == .cash) &&
      draft.budgetUsd <= 0) {
    issues.add(const CampaignIssue(.budget, .budgetRequired));
  }

  range(.wageringMultiplier, draft.wageringMultiplier, 0, _maxWagering);
  range(.bonusExpiryDays, draft.bonusExpiryDays, 1, _maxExpiryDays);

  for (final code in [...draft.allowedCountries, ...draft.blockedCountries]) {
    if (!RegExp(r'^[A-Za-z]{2}$').hasMatch(code.trim())) {
      issues.add(CampaignIssue(.countries, .invalidCountry, value: code));
    }
  }

  return issues;
}

bool _isWholeCents(double amount) =>
    ((amount * 100).roundToDouble() - amount * 100).abs() < 1e-6;

import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/features/promotions/domain/campaign_validation.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';

/// One prize line's inputs.
class PrizeLineInputs {
  PrizeLineInputs({
    required this.tier,
    required bool isIncluded,
    required PrizeKind kind,
    String amount = '',
    String issueCap = '',
    String fallbackCredits = '',
  }) : isIncluded = ValueNotifier(isIncluded),
       kind = ValueNotifier(kind),
       amount = TextEditingController(text: amount),
       issueCap = TextEditingController(text: issueCap),
       fallbackCredits = TextEditingController(text: fallbackCredits);

  final PrizeTier tier;
  final ValueNotifier<bool> isIncluded;
  final ValueNotifier<PrizeKind> kind;
  final TextEditingController amount;
  final TextEditingController issueCap;
  final TextEditingController fallbackCredits;

  void dispose() {
    isIncluded.dispose();
    kind.dispose();
    amount.dispose();
    issueCap.dispose();
    fallbackCredits.dispose();
  }
}

/// What the form turned into: a draft the server would take, or what is
/// wrong with it. [badNumbers] are the inputs that are not numbers at all,
/// by input key; [issues] are the rules a well-formed draft breaks.
typedef CampaignFormResult = ({
  PromotionCampaignDraft? draft,
  Set<String> badNumbers,
  List<CampaignIssue> issues,
});

/// The campaign form's inputs (EG-815), as text — what an admin typed — and
/// the one way they become a [PromotionCampaignDraft].
///
/// Money is in dollars with cents; step odds are percentages with up to two
/// decimals (basis points on the wire); times are UTC `YYYY-MM-DD HH:MM`.
class CampaignFormInputs {
  CampaignFormInputs.fromDraft(PromotionCampaignDraft draft)
    : name = TextEditingController(text: draft.name),
      description = TextEditingController(text: draft.description),
      artUrl = TextEditingController(text: draft.artUrl ?? ''),
      startsAt = TextEditingController(text: formatUtc(draft.startsAt)),
      endsAt = TextEditingController(text: formatUtc(draft.endsAt)),
      gameKind = ValueNotifier(draft.eligibility.gameKind),
      minGames = _int(draft.eligibility.minGames),
      minMoves = _int(draft.eligibility.minMoves),
      minDistinctOpponents = _int(draft.eligibility.minDistinctOpponents),
      isServiceExcluded = ValueNotifier(
        draft.eligibility.isServiceOpponentsExcluded,
      ),
      isLinkedExcluded = ValueNotifier(
        draft.eligibility.isLinkedOpponentsExcluded,
      ),
      pawnsOnEligibility = _int(draft.attempts.pawnsOnEligibility),
      extraPawns = _int(draft.attempts.extraPawns),
      extraEveryGames = _int(draft.attempts.extraEveryGames),
      dailyCap = _int(draft.attempts.dailyCap),
      campaignCap = _int(draft.attempts.campaignCap),
      prizes = [
        for (final tier in PrizeTier.listed)
          _prizeInputs(
            tier,
            draft.prizes.where((prize) => prize.tier == tier).firstOrNull,
          ),
      ],
      captures = [
        for (final step in _sixSteps(draft.pawnPromotion.steps))
          TextEditingController(text: _percent(step.captureBps)),
      ],
      gifts = [
        for (final step in _sixSteps(draft.pawnPromotion.steps))
          TextEditingController(text: _percent(step.giftBps)),
      ],
      weights = {
        for (final tier in PrizeTier.pieces)
          tier: _int(draft.pawnPromotion.promotionWeights[tier] ?? 0),
      },
      budget = TextEditingController(text: _money(draft.budgetUsd)),
      wageringMultiplier = _int(draft.wageringMultiplier),
      bonusExpiryDays = _int(draft.bonusExpiryDays),
      allowedCountries = TextEditingController(
        text: draft.allowedCountries.join(', '),
      ),
      blockedCountries = TextEditingController(
        text: draft.blockedCountries.join(', '),
      );

  final TextEditingController name;
  final TextEditingController description;
  final TextEditingController artUrl;
  final TextEditingController startsAt;
  final TextEditingController endsAt;
  final ValueNotifier<PromotionGameKind> gameKind;
  final TextEditingController minGames;
  final TextEditingController minMoves;
  final TextEditingController minDistinctOpponents;
  final ValueNotifier<bool> isServiceExcluded;
  final ValueNotifier<bool> isLinkedExcluded;
  final TextEditingController pawnsOnEligibility;
  final TextEditingController extraPawns;
  final TextEditingController extraEveryGames;
  final TextEditingController dailyCap;
  final TextEditingController campaignCap;
  final List<PrizeLineInputs> prizes;
  final List<TextEditingController> captures;
  final List<TextEditingController> gifts;
  final Map<PrizeTier, TextEditingController> weights;
  final TextEditingController budget;
  final TextEditingController wageringMultiplier;
  final TextEditingController bonusExpiryDays;
  final TextEditingController allowedCountries;
  final TextEditingController blockedCountries;

  /// Everything that must repaint the form when it changes.
  Listenable get changes => Listenable.merge([
    gameKind,
    isServiceExcluded,
    isLinkedExcluded,
    for (final prize in prizes) ...[prize.isIncluded, prize.kind],
  ]);

  void dispose() {
    for (final notifier in <ChangeNotifier>[
      name,
      description,
      artUrl,
      startsAt,
      endsAt,
      gameKind,
      minGames,
      minMoves,
      minDistinctOpponents,
      isServiceExcluded,
      isLinkedExcluded,
      pawnsOnEligibility,
      extraPawns,
      extraEveryGames,
      dailyCap,
      campaignCap,
      ...captures,
      ...gifts,
      ...weights.values,
      budget,
      wageringMultiplier,
      bonusExpiryDays,
      allowedCountries,
      blockedCountries,
    ]) {
      notifier.dispose();
    }

    for (final prize in prizes) {
      prize.dispose();
    }
  }

  /// The draft the inputs describe, or what keeps them from being one.
  CampaignFormResult read() {
    final bad = <String>{};

    int whole(String key, TextEditingController input) {
      final value = int.tryParse(input.text.trim());

      if (value == null) bad.add(key);

      return value ?? 0;
    }

    int? optionalWhole(String key, TextEditingController input) =>
        input.text.trim().isEmpty ? null : whole(key, input);

    double money(String key, TextEditingController input) {
      final value = double.tryParse(input.text.trim().replaceAll(',', '.'));

      if (value == null) bad.add(key);

      return value ?? 0;
    }

    int bps(String key, TextEditingController input) {
      final text = input.text.trim().replaceAll(',', '.');
      final value = text.isEmpty ? 0 : double.tryParse(text);

      if (value == null) bad.add(key);

      return ((value ?? 0) * 100).round();
    }

    DateTime time(String key, TextEditingController input) {
      final value = parseUtc(input.text);

      if (value == null) bad.add(key);

      return value ?? DateTime.utc(2000);
    }

    final prizeLines = [
      for (final prize in prizes)
        if (prize.isIncluded.value)
          PromotionTierPrize(
            tier: prize.tier,
            kind: prize.kind.value,
            amountUsd: prize.kind.value == .cash
                ? money('amount.${prize.tier.name}', prize.amount)
                : null,
            issueCap: optionalWhole(
              'issueCap.${prize.tier.name}',
              prize.issueCap,
            ),
            fallbackCredits: optionalWhole(
              'fallbackCredits.${prize.tier.name}',
              prize.fallbackCredits,
            ),
          ),
    ];

    final draft = PromotionCampaignDraft(
      name: name.text,
      description: description.text,
      artUrl: artUrl.text.trim().isEmpty ? null : artUrl.text.trim(),
      startsAt: time('startsAt', startsAt),
      endsAt: time('endsAt', endsAt),
      eligibility: PromotionEligibilityRule(
        minGames: whole('minGames', minGames),
        gameKind: gameKind.value,
        minMoves: whole('minMoves', minMoves),
        minDistinctOpponents: whole(
          'minDistinctOpponents',
          minDistinctOpponents,
        ),
        isServiceOpponentsExcluded: isServiceExcluded.value,
        isLinkedOpponentsExcluded: isLinkedExcluded.value,
      ),
      attempts: PromotionAttemptsRule(
        pawnsOnEligibility: whole('pawnsOnEligibility', pawnsOnEligibility),
        extraPawns: whole('extraPawns', extraPawns),
        extraEveryGames: whole('extraEveryGames', extraEveryGames),
        dailyCap: optionalWhole('dailyCap', dailyCap),
        campaignCap: optionalWhole('campaignCap', campaignCap),
      ),
      prizes: prizeLines,
      pawnPromotion: PawnPromotionConfig(
        steps: [
          for (final (index, capture) in captures.indexed)
            PromotionStepBps(
              captureBps: bps('capture.$index', capture),
              giftBps: bps('gift.$index', gifts[index]),
            ),
        ],
        promotionWeights: {
          for (final entry in weights.entries)
            entry.key: whole('weight.${entry.key.name}', entry.value),
        },
      ),
      budgetUsd: money('budget', budget),
      wageringMultiplier: whole('wageringMultiplier', wageringMultiplier),
      bonusExpiryDays: whole('bonusExpiryDays', bonusExpiryDays),
      allowedCountries: _codes(allowedCountries.text),
      blockedCountries: _codes(blockedCountries.text),
    );

    if (bad.isNotEmpty) {
      return (draft: null, badNumbers: bad, issues: const []);
    }

    final issues = validateCampaignDraft(draft);

    return (
      draft: issues.isEmpty ? draft : null,
      badNumbers: bad,
      issues: issues,
    );
  }

  /// A new campaign's starting point: the example of the back's own
  /// documentation, a week from the next hour.
  static PromotionCampaignDraft defaults(DateTime now) {
    final start = DateTime.utc(now.year, now.month, now.day, now.hour + 1);

    return PromotionCampaignDraft(
      name: '',
      startsAt: start,
      endsAt: start.add(const Duration(days: 7)),
      eligibility: const PromotionEligibilityRule(minGames: 50, minMoves: 10),
      attempts: const PromotionAttemptsRule(pawnsOnEligibility: 1),
      prizes: const [
        PromotionTierPrize(
          tier: .gift,
          kind: .cash,
          amountUsd: 0.25,
          fallbackCredits: 1,
        ),
        PromotionTierPrize(
          tier: .knight,
          kind: .cash,
          amountUsd: 1,
          fallbackCredits: 1,
        ),
        PromotionTierPrize(
          tier: .bishop,
          kind: .cash,
          amountUsd: 2,
          fallbackCredits: 2,
        ),
        PromotionTierPrize(
          tier: .rook,
          kind: .cash,
          amountUsd: 5,
          issueCap: 200,
          fallbackCredits: 3,
        ),
        PromotionTierPrize(
          tier: .queen,
          kind: .cash,
          amountUsd: 25,
          issueCap: 20,
          fallbackCredits: 5,
        ),
        PromotionTierPrize(
          tier: .king,
          kind: .cash,
          amountUsd: 500,
          issueCap: 1,
          fallbackCredits: 20,
        ),
      ],
      pawnPromotion: const PawnPromotionConfig(
        steps: [
          PromotionStepBps(captureBps: 1000, giftBps: 1500),
          PromotionStepBps(captureBps: 1500, giftBps: 1500),
          PromotionStepBps(captureBps: 2000, giftBps: 1000),
          PromotionStepBps(captureBps: 2500, giftBps: 1000),
          PromotionStepBps(captureBps: 3000, giftBps: 500),
          PromotionStepBps(captureBps: 3500, giftBps: 500),
        ],
        promotionWeights: {
          PrizeTier.knight: 600,
          PrizeTier.bishop: 250,
          PrizeTier.rook: 110,
          PrizeTier.queen: 39,
          PrizeTier.king: 1,
        },
      ),
      budgetUsd: 1500,
      wageringMultiplier: 5,
    );
  }
}

/// [at] as the form's machine format, `YYYY-MM-DD HH:MM` in UTC — digits in
/// every language, since that is what the field reads back.
String formatUtc(DateTime at) {
  final utc = at.toUtc();

  String two(int n) => n.toString().padLeft(2, '0');

  return '${utc.year.toString().padLeft(4, '0')}-${two(utc.month)}-'
      '${two(utc.day)} ${two(utc.hour)}:${two(utc.minute)}';
}

/// `YYYY-MM-DD HH:MM` read as UTC; null for anything else.
DateTime? parseUtc(String text) {
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})$',
  ).firstMatch(text.trim());

  if (match == null) return null;

  final parts = [
    for (final group in Iterable<int>.generate(5, (i) => i + 1))
      int.parse(match.group(group)!),
  ];

  final at = DateTime.utc(parts[0], parts[1], parts[2], parts[3], parts[4]);

  // DateTime rolls 2026-02-31 over to March; a date that does not exist is
  // a typo, not a request.
  final isReal = at.month == parts[1] && at.day == parts[2] && parts[3] < 24;

  return isReal ? at : null;
}

TextEditingController _int(int? value) =>
    TextEditingController(text: value?.toString() ?? '');

String _money(double value) => value.toStringAsFixed(2);

String _percent(int bps) {
  final text = (bps / 100).toStringAsFixed(2);

  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}

List<PromotionStepBps> _sixSteps(List<PromotionStepBps> steps) => [
  for (final index in Iterable<int>.generate(6))
    index < steps.length ? steps[index] : const PromotionStepBps(captureBps: 0),
];

PrizeLineInputs _prizeInputs(PrizeTier tier, PromotionTierPrize? prize) =>
    PrizeLineInputs(
      tier: tier,
      isIncluded: prize != null,
      kind: prize?.kind == .trophy ? .trophy : .cash,
      amount: prize?.amountUsd == null ? '' : _money(prize!.amountUsd!),
      issueCap: prize?.issueCap?.toString() ?? '',
      fallbackCredits: prize?.fallbackCredits?.toString() ?? '',
    );

List<String> _codes(String text) => text
    .split(RegExp('[,; ]+'))
    .map((code) => code.trim())
    .where((code) => code.isNotEmpty)
    .toList();

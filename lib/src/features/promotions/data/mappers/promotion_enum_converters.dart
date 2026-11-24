import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';

/// The back's upper-case enum words, both ways (EG-815).
///
/// A word this build has not heard of reads as the `unknown` value rather
/// than throwing: the server growing a tier or a status must not blank a
/// campaign page for a client that has not shipped yet.
PrizeTier tierFromWire(String source) => switch (source) {
  'GIFT' => .gift,
  'KNIGHT' => .knight,
  'BISHOP' => .bishop,
  'ROOK' => .rook,
  'QUEEN' => .queen,
  'KING' => .king,
  _ => .unknown,
};

PrizeTier? tierFromWireOrNull(String? source) =>
    source == null ? null : tierFromWire(source);

String tierToWire(PrizeTier tier) => switch (tier) {
  .gift => 'GIFT',
  .knight => 'KNIGHT',
  .bishop => 'BISHOP',
  .rook => 'ROOK',
  .queen => 'QUEEN',
  .king => 'KING',
  .unknown => throw ArgumentError.value(tier, 'tier', 'cannot be sent'),
};

PrizeKind kindFromWire(String source) => switch (source) {
  'CASH' => .cash,
  'TROPHY' => .trophy,
  'AI_CREDITS' => .aiCredits,
  _ => .unknown,
};

PrizeKind? kindFromWireOrNull(String? source) =>
    source == null ? null : kindFromWire(source);

String kindToWire(PrizeKind kind) => switch (kind) {
  .cash => 'CASH',
  .trophy => 'TROPHY',
  .aiCredits => 'AI_CREDITS',
  .unknown => throw ArgumentError.value(kind, 'kind', 'cannot be sent'),
};

PrizeFallbackReason? fallbackReasonFromWire(String? source) => switch (source) {
  null => null,
  'TIER_CAP' => .tierCap,
  'BUDGET_EXHAUSTED' => .budgetExhausted,
  _ => .unknown,
};

PromotionCampaignStatus campaignStatusFromWire(String source) =>
    switch (source) {
      'DRAFT' => .draft,
      'ACTIVE' => .active,
      'CLOSED' => .closed,
      _ => .unknown,
    };

PromotionMechanic mechanicFromWire(String source) => switch (source) {
  'PAWN_PROMOTION' => .pawnPromotion,
  _ => .unknown,
};

PromotionAttemptStatus attemptStatusFromWire(String source) => switch (source) {
  'IN_PROGRESS' => .inProgress,
  'CAPTURED' => .captured,
  'PROMOTED' => .promoted,
  _ => .unknown,
};

PromotionStepOutcome stepOutcomeFromWire(String source) => switch (source) {
  'ADVANCE' => .advance,
  'GIFT' => .gift,
  'CAPTURED' => .captured,
  _ => .unknown,
};

PromotionGameKind gameKindFromWire(String source) => switch (source) {
  'RATED' => .rated,
  'STAKED' => .staked,
  _ => .any,
};

String gameKindToWire(PromotionGameKind kind) => switch (kind) {
  .any => 'ANY',
  .rated => 'RATED',
  .staked => 'STAKED',
};

PromotionExclusionReason exclusionFromWire(String source) => switch (source) {
  'ANNULLED' => .annulled,
  'SERVICE_OPPONENT' => .serviceOpponent,
  'LINKED_OPPONENT' => .linkedOpponent,
  'NOT_RATED' => .notRated,
  'NOT_STAKED' => .notStaked,
  'TOO_SHORT' => .tooShort,
  _ => .unknown,
};

/// Reasons this build cannot name are summed into one `unknown` count.
Map<PromotionExclusionReason, int> exclusionsFromWire(
  Map<String, int> source,
) => source.entries.fold({}, (out, entry) {
  final reason = exclusionFromWire(entry.key);

  return out..update(
    reason,
    (count) => count + entry.value,
    ifAbsent: () => entry.value,
  );
});

Map<PrizeTier, int> weightsFromWire(Map<String, int> source) => {
  for (final entry in source.entries)
    if (tierFromWire(entry.key) case final tier when tier.isPiece)
      tier: entry.value,
};

Map<String, int> weightsToWire(Map<PrizeTier, int> source) => {
  for (final entry in source.entries)
    if (entry.key.isPiece) tierToWire(entry.key): entry.value,
};

DateTime epochToDateTime(int source) =>
    DateTime.fromMillisecondsSinceEpoch(source, isUtc: true);

DateTime? epochToDateTimeOrNull(int? source) =>
    source == null ? null : epochToDateTime(source);

int dateTimeToEpoch(DateTime source) => source.millisecondsSinceEpoch;

/// An amount as the back's whole-cents BigDecimal accepts it.
double toCents(double source) => (source * 100).roundToDouble() / 100;

double? toCentsOrNull(double? source) =>
    source == null ? null : toCents(source);

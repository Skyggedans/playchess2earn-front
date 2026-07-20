import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';

/// The player-level ladder. Reaching the last one is terminal — there is nothing
/// above Grandmaster.
const List<String> trophyLevelKeys = [
  'pawn',
  'knight',
  'bishop',
  'rook',
  'queen',
  'king',
  'grandmaster',
];

/// XP required per level.
const int xpPerLevel = 600;

/// A trophy's progress resolved against its tiers: which tier is reached, what
/// the next target is, and what the tiers reached so far are worth.
class TrophyState {
  const TrophyState({
    required this.tier,
    required this.nextTier,
    required this.nextTarget,
    required this.earnedXp,
    required this.tiersEarned,
    required this.isDone,
  });

  /// The highest tier reached, or null below bronze.
  final TrophyTier? tier;

  /// The tier being worked towards, or null once [isDone].
  final TrophyTier? nextTier;

  /// The target the progress bar fills towards — the *next* tier's, not gold's.
  final int nextTarget;

  final int earnedXp;

  /// How many of this trophy's tiers are earned, for the "tiers earned" tally.
  final int tiersEarned;

  /// Gold reached (or, for a single trophy, earned at all).
  final bool isDone;
}

/// How many tiers a trophy actually offers.
///
/// A single trophy offers one, not three: its three targets are equal and only
/// bronze pays, so counting the padding would inflate the tally's denominator
/// (19 trophies offer 53 tiers, not 57).
int tiersOfferedBy(Trophy trophy) => trophy.xp.where((x) => x > 0).length;

/// Resolves [trophy]'s raw `have` against its tiers.
///
/// A single trophy is binary: earning it is reaching bronze *and* being done, so
/// it has no silver to move on to. XP and tiers only count where a tier actually
/// pays — which is what stops a single trophy's three equal targets from being
/// credited three times.
TrophyState trophyStateOf(Trophy trophy) {
  final reachedIndex = trophy.single
      ? (trophy.have >= trophy.tiers.first ? 0 : -1)
      : trophy.tiers.lastIndexWhere((target) => trophy.have >= target);

  final reached = trophy.tiers.indexed
      .where((e) => trophy.have >= e.$2 && trophy.xp[e.$1] > 0)
      .toList();

  final earnedXp = reached.fold(0, (sum, e) => sum + trophy.xp[e.$1]);

  final isDone = trophy.single
      ? reachedIndex >= 0
      : reachedIndex == trophy.tiers.length - 1;

  final nextIndex = isDone ? reachedIndex : reachedIndex + 1;

  return TrophyState(
    tier: reachedIndex >= 0 ? TrophyTier.values[reachedIndex] : null,
    nextTier: isDone ? null : TrophyTier.values[nextIndex],
    nextTarget: trophy.tiers[nextIndex.clamp(0, trophy.tiers.length - 1)],
    earnedXp: earnedXp,
    tiersEarned: reached.length,
    isDone: isDone,
  );
}

/// Where a player sits on the level ladder, given their total earned XP.
class PlayerLevel {
  const PlayerLevel({
    required this.level,
    required this.nameKey,
    required this.nextNameKey,
    required this.intoLevel,
    required this.perLevel,
  });

  /// 1-based, for display ("L3").
  final int level;

  final String nameKey;

  /// The level being worked towards, or null at the top of the ladder.
  final String? nextNameKey;

  /// XP earned into the current level; never exceeds [perLevel].
  final int intoLevel;

  final int perLevel;

  /// 0..1, for the dial. Full at the terminal level.
  double get progress => nextNameKey == null ? 1 : intoLevel / perLevel;
}

/// The level [totalXp] buys.
///
/// The top level is terminal: [PlayerLevel.nextNameKey] goes null and the dial
/// reads full, rather than reporting progress towards itself. That case is
/// reachable — Grandmaster costs 3,600 XP and the live trophies are worth 5,620
/// — so overflowing past it would show a real player "2,020 / 600 XP".
PlayerLevel playerLevel(int totalXp) {
  final lastIndex = trophyLevelKeys.length - 1;
  final index = (totalXp ~/ xpPerLevel).clamp(0, lastIndex);
  final isTerminal = index == lastIndex;

  return PlayerLevel(
    level: index + 1,
    nameKey: trophyLevelKeys[index],
    nextNameKey: isTerminal ? null : trophyLevelKeys[index + 1],
    intoLevel: isTerminal ? xpPerLevel : totalXp - index * xpPerLevel,
    perLevel: xpPerLevel,
  );
}

/// Total XP across [trophies] — what [playerLevel] consumes.
int totalEarnedXp(Iterable<Trophy> trophies) =>
    trophies.fold(0, (sum, t) => sum + trophyStateOf(t).earnedXp);

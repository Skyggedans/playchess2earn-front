import 'package:freezed_annotation/freezed_annotation.dart';

part 'trophy.freezed.dart';

/// The stable identity of a trophy. The backend sends the key and the numbers;
/// the name, description and unit are copy and live in this app's i18n.
enum TrophyKey {
  climber,
  streak,
  giantKiller,
  marathon,
  allRounder,
  nightOwl,
  firstCash,
  highRoller,
  comeback,
  debut,
  podium,
  champion,
  circle,
  duo,
  rivalry,
  recruiter,
  cleanHands,
  goodSport,
  juror,
}

/// The filter group a trophy sits under on the Trophies tab.
enum TrophyCategory { mastery, grind, earnings, tournaments, social, fairplay }

/// How prestigious a trophy is — drives the medal's colour, glow and sparkle.
enum TrophyRarity { common, rare, epic, legendary }

/// Why a trophy cannot be earned right now. Absent means it is live.
enum TrophyLock {
  /// The feature it measures does not exist yet (tournaments, the wallet).
  comingSoon,

  /// Only moderators can make progress on it.
  moderatorOnly,
}

/// A tier of a trophy, in ascending order of difficulty.
enum TrophyTier { bronze, silver, gold }

/// One trophy: the rules the backend set, plus this user's progress on them.
///
/// [tiers] and [xp] always hold three entries — bronze, silver, gold. A [single]
/// trophy is binary: its targets are equal and only bronze pays, which keeps the
/// tier arithmetic uniform rather than needing a second code path.
///
/// The earned XP and the tier reached are deliberately not fields: they are
/// arithmetic over [tiers]/[xp]/[have], derived in `trophy_state.dart`.
@Freezed(fromJson: false, toJson: false)
abstract class Trophy with _$Trophy {
  const factory Trophy({
    required TrophyKey key,
    required TrophyCategory category,
    required TrophyRarity rarity,
    required List<int> tiers,
    required List<int> xp,
    required bool single,
    required int have,

    /// Nickname of the opponent faced most; only [TrophyKey.rivalry] sets it.
    String? rival,
    TrophyLock? lock,
  }) = _Trophy;
}

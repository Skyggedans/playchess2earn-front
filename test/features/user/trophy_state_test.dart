import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/trophy_catalog.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/trophy_state.dart';

import 'trophy_fixtures.dart';

Trophy _tiered(int have) => Trophy(
  key: .streak,
  category: .mastery,
  rarity: .epic,
  tiers: const [3, 7, 15],
  xp: const [40, 100, 250],
  single: false,
  have: have,
);

Trophy _single(int have) => Trophy(
  key: .firstCash,
  category: .earnings,
  rarity: .common,
  tiers: const [1, 1, 1],
  xp: const [30, 0, 0],
  single: true,
  have: have,
);

void main() {
  group('trophyStateOf — tiers', () {
    test('is untiered below bronze', () {
      expect(trophyStateOf(_tiered(2)).tier, isNull);
    });

    test('reaches a tier exactly on its target, not one past it', () {
      expect(trophyStateOf(_tiered(2)).tier, isNull);
      expect(trophyStateOf(_tiered(3)).tier, TrophyTier.bronze);
      expect(trophyStateOf(_tiered(4)).tier, TrophyTier.bronze);

      expect(trophyStateOf(_tiered(6)).tier, TrophyTier.bronze);
      expect(trophyStateOf(_tiered(7)).tier, TrophyTier.silver);
      expect(trophyStateOf(_tiered(8)).tier, TrophyTier.silver);

      expect(trophyStateOf(_tiered(14)).tier, TrophyTier.silver);
      expect(trophyStateOf(_tiered(15)).tier, TrophyTier.gold);
      expect(trophyStateOf(_tiered(16)).tier, TrophyTier.gold);
    });

    test('aims at the next tier, so the bar fills toward it and not gold', () {
      expect(trophyStateOf(_tiered(2)).nextTarget, 3);
      expect(trophyStateOf(_tiered(4)).nextTarget, 7);
      expect(trophyStateOf(_tiered(8)).nextTarget, 15);
    });

    test('stops aiming once gold is reached', () {
      final state = trophyStateOf(_tiered(99));

      expect(state.isDone, isTrue);
      expect(state.nextTier, isNull);
      // Stays on gold rather than running off the end of the tier list.
      expect(state.nextTarget, 15);
    });

    test('names the tier being worked toward', () {
      expect(trophyStateOf(_tiered(2)).nextTier, TrophyTier.bronze);
      expect(trophyStateOf(_tiered(4)).nextTier, TrophyTier.silver);
      expect(trophyStateOf(_tiered(8)).nextTier, TrophyTier.gold);
    });
  });

  group('trophyStateOf — XP', () {
    test('credits nothing below bronze', () {
      expect(trophyStateOf(_tiered(2)).earnedXp, 0);
    });

    test('accumulates every tier passed', () {
      expect(trophyStateOf(_tiered(3)).earnedXp, 40);
      expect(trophyStateOf(_tiered(7)).earnedXp, 140);
      expect(trophyStateOf(_tiered(15)).earnedXp, 390);
    });

    test('pays a single trophy once, not once per equal target', () {
      // Its three targets are all 1, so a naive sum would credit silver and
      // gold too — which is exactly what the zero XP on those tiers prevents.
      expect(trophyStateOf(_single(1)).earnedXp, 30);
      expect(trophyStateOf(_single(500)).earnedXp, 30);
    });
  });

  group('trophyStateOf — single trophies', () {
    test('is unearned below its target', () {
      final state = trophyStateOf(_single(0));

      expect(state.tier, isNull);
      expect(state.isDone, isFalse);
    });

    test('is done the moment it is earned — there is no silver to chase', () {
      final state = trophyStateOf(_single(1));

      expect(state.tier, TrophyTier.bronze);
      expect(state.isDone, isTrue);
      expect(state.nextTier, isNull);
    });
  });

  group('playerLevel', () {
    test('starts at Pawn with no XP', () {
      final level = playerLevel(0);

      expect(level.level, 1);
      expect(level.nameKey, 'pawn');
      expect(level.intoLevel, 0);
    });

    test('turns over exactly on the level cost', () {
      expect(playerLevel(599).nameKey, 'pawn');
      expect(playerLevel(600).nameKey, 'knight');
      expect(playerLevel(601).nameKey, 'knight');
    });

    test('counts XP into the current level, not the total', () {
      expect(playerLevel(650).intoLevel, 50);
      expect(playerLevel(1250).intoLevel, 50);
    });

    test('reaches Grandmaster at the top of the ladder', () {
      expect(playerLevel(3599).nameKey, 'king');
      expect(playerLevel(3600).nameKey, 'grandmaster');
      expect(playerLevel(3600).level, trophyLevelKeys.length);
    });

    test('does not overflow past Grandmaster', () {
      // The live trophies are worth 5,620 XP and the ladder costs 3,600, so a
      // maxed player really does land here. Carrying the surplus would show
      // them "2,020 / 600 XP to Grandmaster" and a dial past full.
      final level = playerLevel(9999);

      expect(level.nameKey, 'grandmaster');
      expect(level.nextNameKey, isNull);
      expect(level.intoLevel, xpPerLevel);
      expect(level.progress, 1);
    });

    test('never points at itself as the next level', () {
      expect(playerLevel(3600).nextNameKey, isNull);
      expect(playerLevel(3000).nextNameKey, 'grandmaster');
    });

    test('progress is a fraction of the current level', () {
      expect(playerLevel(300).progress, 0.5);
      expect(playerLevel(0).progress, 0);
    });
  });

  group('tiers earned / offered', () {
    test('counts the tiers passed, not the trophy', () {
      expect(trophyStateOf(_tiered(2)).tiersEarned, 0);
      expect(trophyStateOf(_tiered(3)).tiersEarned, 1);
      expect(trophyStateOf(_tiered(7)).tiersEarned, 2);
      expect(trophyStateOf(_tiered(15)).tiersEarned, 3);
    });

    test('a single trophy earns one tier, never three', () {
      expect(trophyStateOf(_single(0)).tiersEarned, 0);
      expect(trophyStateOf(_single(1)).tiersEarned, 1);
    });

    test('a single trophy offers one tier — its equal targets are padding', () {
      expect(tiersOfferedBy(_tiered(0)), 3);
      expect(tiersOfferedBy(_single(0)), 1);
    });

    test('the demo set offers 53 tiers, matching the mockup', () {
      // 17 tiered x 3 + 2 single x 1. Counting the single trophies' padded
      // targets would say 57 and quietly disagree with the design.
      expect(trophyCatalogFixture.fold(0, (s, t) => s + tiersOfferedBy(t)), 53);
    });
  });

  group('totalEarnedXp', () {
    test('sums across trophies', () {
      expect(totalEarnedXp([_tiered(7), _single(1)]), 170);
    });

    test('is 0 for an empty list', () {
      expect(totalEarnedXp([]), 0);
    });

    test('demo data lands mid-ladder, which is what the mockup shows', () {
      final level = playerLevel(totalEarnedXp(trophyCatalogFixture));

      expect(level.nextNameKey, isNotNull);
    });
  });

  group('demo data', () {
    test('covers every trophy key so the demo tab is the real grid', () {
      expect(
        trophyCatalogFixture.map((t) => t.key).toSet(),
        TrophyKey.values.toSet(),
      );
    });

    test('locks exactly the trophies with no data source yet', () {
      final locked = trophyCatalogFixture
          .where((t) => t.lock != null)
          .map((t) => t.key);

      expect(
        locked,
        containsAll([
          TrophyKey.giantKiller,
          TrophyKey.highRoller,
          TrophyKey.comeback,
          TrophyKey.debut,
          TrophyKey.podium,
          TrophyKey.champion,
          TrophyKey.juror,
        ]),
      );
    });

    test('gives every trophy three tiers and three rewards', () {
      for (final trophy in trophyCatalogFixture) {
        expect(trophy.tiers, hasLength(3), reason: '${trophy.key} tiers');
        expect(trophy.xp, hasLength(3), reason: '${trophy.key} xp');
      }
    });
  });
}

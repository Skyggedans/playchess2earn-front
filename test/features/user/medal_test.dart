import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/trophy_catalog.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/medal.dart';

Future<void> _pump(WidgetTester tester, Widget medal) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: darkTheme,
      home: Scaffold(body: Center(child: medal)),
    ),
  );
}

void main() {
  // There is no golden infrastructure in this repo, so painting is verified by
  // exercising the whole state matrix: a null ramp lookup or a malformed Path
  // throws during paint, which is exactly the class of bug hand-porting 19 SVGs
  // invites.
  group('paints every emblem in every state', () {
    for (final emblem in TrophyEmblem.values) {
      testWidgets('${emblem.name} paints across tiers and rarities', (
        tester,
      ) async {
        for (final tier in [null, ...TrophyTier.values]) {
          for (final rarity in TrophyRarity.values) {
            await _pump(
              tester,
              Medal(
                emblem: emblem,
                color: rarityColors[rarity]!,
                tier: tier,
                rarity: rarity,
                size: 52,
              ),
            );

            expect(tester.takeException(), isNull);
          }
        }
      });
    }
  });

  testWidgets('paints when locked', (tester) async {
    for (final emblem in TrophyEmblem.values) {
      await _pump(
        tester,
        Medal(
          emblem: emblem,
          color: rarityColors[TrophyRarity.legendary]!,
          rarity: TrophyRarity.legendary,
          isLocked: true,
        ),
      );

      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('shows the check badge only once done', (tester) async {
    await _pump(
      tester,
      Medal(
        emblem: TrophyEmblem.cup,
        color: rarityColors[TrophyRarity.rare]!,
        tier: TrophyTier.gold,
        isDone: true,
      ),
    );

    expect(find.byIcon(Icons.check), findsOneWidget);

    await _pump(
      tester,
      Medal(
        emblem: TrophyEmblem.cup,
        color: rarityColors[TrophyRarity.rare]!,
        tier: TrophyTier.gold,
      ),
    );

    expect(find.byIcon(Icons.check), findsNothing);
  });

  testWidgets('honours its size', (tester) async {
    await _pump(
      tester,
      Medal(
        emblem: TrophyEmblem.flame,
        color: rarityColors[TrophyRarity.epic]!,
        size: 44,
      ),
    );

    expect(tester.getSize(find.byType(Medal)), const Size(44, 44));
  });

  test('every trophy has an emblem', () {
    for (final key in TrophyKey.values) {
      expect(emblemDrawers[emblemFor(key)], isNotNull, reason: key.name);
    }
  });

  test('every emblem has a drawer — the fallback is never load-bearing', () {
    for (final emblem in TrophyEmblem.values) {
      expect(emblemDrawers[emblem], isNotNull, reason: emblem.name);
    }
  });
}

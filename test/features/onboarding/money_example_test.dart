import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/money_example.dart';

/// The money step's worked example comes from one stake and one rate, so its
/// stake, pot, fee and payout can never disagree with each other (EG-769). The
/// fee is the server's: the rate times the loser's stake, rounded half-up to
/// the cent (`MoneyService` settles it with `setScale(2, HALF_UP)`).
void main() {
  test('the default rate is the server default of 5%', () {
    expect(defaultSettlementRakeBps, 500);
  });

  test(
    r'two $10 stakes at 5% make a $20 pot, a 50¢ fee and a $19.50 payout',
    () {
      final example = MoneyExample.from(rakeBps: 500);

      expect(example.stakeCents, 1000);
      expect(example.potCents, 2000);
      expect(example.feeCents, 50);
      expect(example.payoutCents, 1950);
      expect(example.rakeBps, 500);
    },
  );

  test('every figure follows the rate the server sends', () {
    final example = MoneyExample.from(rakeBps: 700);

    expect(example.feeCents, 70);
    expect(example.payoutCents, 1930);
    expect(example.payoutCents + example.feeCents, example.potCents);
  });

  test('a fee of half a cent rounds up, as the server rounds it', () {
    final example = MoneyExample.from(rakeBps: 125);

    expect(example.feeCents, 13);
    expect(example.payoutCents, 1987);
  });

  test('no rate, or one that is not a rate, falls back to the default', () {
    for (final bps in [null, -1, 10001]) {
      final example = MoneyExample.from(rakeBps: bps);

      expect(example.rakeBps, defaultSettlementRakeBps, reason: '$bps');
      expect(example.payoutCents, 1950, reason: '$bps');
    }
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/referral_format.dart';

void main() {
  group('formatReferralMoney', () {
    test('drops the cents on a whole amount', () {
      expect(formatReferralMoney(5), '5');
      expect(formatReferralMoney(190), '190');
    });

    test('keeps the cents when there are any', () {
      expect(formatReferralMoney(5.5), '5.50');
      expect(formatReferralMoney(0.25), '0.25');
    });
  });

  group('formatReferralMoneyExact', () {
    test('always shows cents so the reward split adds up on sight', () {
      expect(formatReferralMoneyExact(25), '25.00');
      expect(formatReferralMoneyExact(0), '0.00');
    });
  });

  group('formatAccrual', () {
    test('signs a credit', () {
      expect(formatAccrual(5), r'+$5.00');
    });

    test('signs a debit with a real minus, not a hyphen', () {
      expect(formatAccrual(-10), '−\$10.00');
    });

    test('treats zero as a credit rather than printing a bare figure', () {
      expect(formatAccrual(0), r'+$0.00');
    });
  });

  group('percentOf', () {
    test('rounds to whole percent', () {
      expect(percentOf(7, 24), 29);
      expect(percentOf(11, 24), 46);
    });

    test(
      'is 0 when there is no total — a fresh funnel, not a divide by zero',
      () {
        expect(percentOf(0, 0), 0);
      },
    );

    test('is 100 when every one converts', () {
      expect(percentOf(11, 11), 100);
    });
  });

  group('splitAroundAmount', () {
    test('splits around the slot', () {
      final (before, after) = splitAroundAmount(
        'you earn $amountSlot in credit',
      );

      expect(before, 'you earn ');
      expect(after, ' in credit');
    });

    test('returns the whole string as prefix when the slot is absent', () {
      final (before, after) = splitAroundAmount('no slot here');

      expect(before, 'no slot here');
      expect(after, '');
    });
  });

  group('splitScheme', () {
    test('separates the scheme so it can be dimmed', () {
      final (scheme, rest) = splitScheme('https://playchess2earn.com/join/ABC');

      expect(scheme, 'https://');
      expect(rest, 'playchess2earn.com/join/ABC');
    });

    test('leaves a schemeless string intact', () {
      final (scheme, rest) = splitScheme('playchess2earn.com/join/ABC');

      expect(scheme, '');
      expect(rest, 'playchess2earn.com/join/ABC');
    });
  });
}

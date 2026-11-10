import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The sign-in and sign-up pages say nothing that is not true (EG-719). They
/// printed a player count, a payout total, "instant withdrawals" and a licence
/// in 40+ jurisdictions, none of which exists, and a real-money notice while
/// balances are test money.
void main() {
  test('the auth pages carry no invented figures, licence or money notice', () {
    final auth = File(
      'lib/src/features/auth/i18n/auth_en.i18n.json',
    ).readAsStringSync();

    for (final claim in [
      '12,408',
      r'$1.2M',
      'Instant withdrawals',
      'Licensed in',
      'Provably fair',
      'Real-money play',
    ]) {
      expect(auth, isNot(contains(claim)), reason: claim);
    }

    // The keys are gone with their text, so no widget can still print them.
    final strings = jsonDecode(auth) as Map<String, dynamic>;
    final rail = strings['rail'] as Map<String, dynamic>;
    final legal = strings['legal'] as Map<String, dynamic>;

    expect(rail.keys, isNot(contains('stat')));
    expect(rail.keys, isNot(contains('markLicensed')));
    expect(rail.keys, isNot(contains('markWithdrawals')));
    expect(legal.keys, isNot(contains('note')));
  });
}

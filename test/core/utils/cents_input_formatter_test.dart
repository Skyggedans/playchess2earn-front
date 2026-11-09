import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/utils/cents_input_formatter.dart';

/// A money field keeps to whole cents (EG-713): the server refuses a fraction
/// of a cent since EG-692, so a player who types one is stopped while typing
/// rather than met by an error after Submit.
void main() {
  String typed(String before, String after) => const CentsInputFormatter()
      .formatEditUpdate(
        TextEditingValue(text: before),
        TextEditingValue(
          text: after,
          selection: TextSelection.collapsed(offset: after.length),
        ),
      )
      .text;

  test('whole dollars and up to two decimals pass', () {
    expect(typed('', '5'), '5');
    expect(typed('5', '5.'), '5.');
    expect(typed('5.0', '5.01'), '5.01');
    expect(typed('', '1000.5'), '1000.5');
  });

  test('a third decimal is refused, keeping what was there', () {
    expect(typed('5.00', '5.005'), '5.00');
  });

  test('a second decimal point is refused', () {
    expect(typed('5.0', '5.0.'), '5.0');
  });

  test('letters, signs and spaces are refused', () {
    expect(typed('5', '5a'), '5');
    expect(typed('', '-5'), '');
    expect(typed('5', '5 '), '5');
  });

  test('a comma is read as the decimal point', () {
    expect(typed('5', '5,'), '5.');
    expect(typed('5,5', '5,55'), '5.55');
  });

  test('every money field the app has uses it', () {
    const fields = [
      'lib/src/features/shared/presentation/widgets/money_input.dart',
      'lib/src/features/wallet/presentation/dialogs/wallet_withdraw_dialog.dart',
      'lib/src/features/wallet/presentation/steps/deposit_amount_step.dart',
      'lib/src/features/wallet/presentation/pages/admin_test_money_page.dart',
      'lib/src/features/settings/presentation/widgets/sections/payments_section.dart',
      'lib/src/features/sponsor/presentation/dialogs/mission_add_dialog.dart',
    ];

    for (final path in fields) {
      expect(
        File(path).readAsStringSync(),
        contains('CentsInputFormatter()'),
        reason: path,
      );
    }
  });
}

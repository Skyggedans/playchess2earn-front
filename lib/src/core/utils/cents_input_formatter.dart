import 'package:flutter/services.dart';

/// Keeps a money field to what the server accepts: digits, one decimal point
/// and at most two decimals (EG-713). The server refuses a fraction of a cent
/// since EG-692, so a player who types one is stopped while typing rather than
/// met by an error after Submit. A comma is read as the decimal point, as many
/// keyboards put it there.
class CentsInputFormatter extends TextInputFormatter {
  const CentsInputFormatter();

  static final _cents = RegExp(r'^\d*\.?\d{0,2}$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(',', '.');

    if (!_cents.hasMatch(text)) return oldValue;

    return newValue.copyWith(text: text);
  }
}

import 'package:flutter/services.dart';

/// Keeps a money field to what the server accepts (EG-713). Not built yet.
class CentsInputFormatter extends TextInputFormatter {
  const CentsInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue;
}

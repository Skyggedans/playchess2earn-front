import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

/// A money input, prefixed with the coin so nobody has to guess the currency.
///
/// The one money field of the app: the wizard's prize fund and the sponsor's
/// contribution both use it. A problem with the amount goes in [errorText] so
/// it is printed under the field it is about, not somewhere above a button.
class MoneyInput extends StatelessWidget {
  const MoneyInput({
    super.key,
    required this._label,
    required this._value,
    required this._onChanged,
    this._errorText,
    this._isEnabled = true,
  });

  final String _label;
  final double _value;
  final ValueChanged<double> _onChanged;

  /// Shown under the field while it is not null.
  final String? _errorText;

  /// Off while the bounds the amount is judged against are still unknown.
  final bool _isEnabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        if (_label.isNotEmpty) ...[
          Text(_label, style: AppText.captionFaint),
          const SizedBox(height: 5),
        ],
        TextFormField(
          enabled: _isEnabled,
          // Plain digits, not `formatMoney`'s grouped `1,500`: the formatter
          // below strips the comma, which would turn it into 1.500.
          // A zero starts empty: a "0" already in the box turns a typed 5 into 05.
          initialValue: _value == 0 ? '' : formatCoinAmount(_value),
          keyboardType: .number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          decoration: InputDecoration(
            errorText: _errorText,
            prefixIcon: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Coin(size: 14),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
          ),
          // Nothing parsable (an emptied box, a lone dot) is zero, not "keep the
          // last amount": the figure on screen and the one reported must agree.
          onChanged: (text) => _onChanged(double.tryParse(text) ?? 0),
        ),
      ],
    );
  }
}

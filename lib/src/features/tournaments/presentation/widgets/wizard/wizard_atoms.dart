import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// The shared shell every wizard step sits in.
class WizardStepFrame extends StatelessWidget {
  const WizardStepFrame({
    super.key,
    required this._title,
    required this._subtitle,
    required this._children,
  });

  final String _title;
  final String _subtitle;
  final List<Widget> _children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          crossAxisAlignment: .start,
          children: [
            Expanded(child: Text(_title, style: AppText.h2)),
            // Every step of the mockup has one. Clicking the backdrop and Esc
            // already closed the dialog, but neither is visible, and on the
            // steps after the first there was no way out on screen at all.
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(_subtitle, style: AppText.bodyDim),
        const SizedBox(height: 22),
        ..._children,
      ],
    );
  }
}

/// A labelled field. An empty [label] renders the control alone, for the steps
/// whose choice is the heading.
class WizardField extends StatelessWidget {
  const WizardField({
    super.key,
    required this._label,
    required this._child,
    this._hint,
  });

  final String _label;
  final Widget _child;
  final String? _hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          if (_label.isNotEmpty) ...[
            Row(
              crossAxisAlignment: .baseline,
              textBaseline: .alphabetic,
              children: [
                Text(_label, style: AppText.fieldLabel),
                if (_hint != null) ...[
                  const SizedBox(width: 8),
                  // Flexible, not bare: the longest hints are wider than the
                  // dialog's own column at its maximum width, and a label row
                  // that overflows hides the very sentence it exists to say.
                  Flexible(child: Text(_hint, style: AppText.captionFaint)),
                ],
              ],
            ),
            const SizedBox(height: 8),
          ],
          _child,
        ],
      ),
    );
  }
}

/// A selectable card: an icon, a name, and one line saying what it means.
class WizardOption extends StatelessWidget {
  const WizardOption({
    super.key,
    required this._title,
    required this._description,
    required this._isSelected,
    required this._onTap,
    this._icon,
  });

  final String _title;
  final String _description;
  final bool _isSelected;
  final VoidCallback _onTap;
  final IconData? _icon;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      behavior: .opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _isSelected ? Palette.yellowFill08 : Palette.navy2,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: _isSelected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Row(
          crossAxisAlignment: .start,
          children: [
            if (_icon != null) ...[
              Icon(
                _icon,
                size: 20,
                color: _isSelected ? Palette.yellow : Palette.inkDim,
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(_title, style: AppText.bodyBold),
                  if (_description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(_description, style: AppText.captionFaint),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A whole-number input with a unit label, clamped to its own bounds so a
/// typo can never send the server something it will refuse.
class WizardNumberInput extends StatelessWidget {
  const WizardNumberInput({
    super.key,
    required this._value,
    required this._suffix,
    required this._min,
    required this._max,
    required this._onChanged,
  });

  final int _value;
  final String _suffix;
  final int _min;
  final int _max;
  final ValueChanged<int> _onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: '$_value',
      keyboardType: .number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(suffixText: _suffix),
      onChanged: (text) {
        final parsed = int.tryParse(text);

        if (parsed == null) return;

        _onChanged(parsed.clamp(_min, _max));
      },
    );
  }
}

/// A headline figure with its explanation — the deposit, the projected pool.
class WizardTotalRow extends StatelessWidget {
  const WizardTotalRow({
    super.key,
    required this._title,
    required this._description,
    required this._amount,
  });

  final String _title;
  final String _description;
  final double _amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(_title, style: AppText.bodyBold),
                const SizedBox(height: 3),
                Text(_description, style: AppText.captionFaint),
              ],
            ),
          ),
          CoinAmount(
            amount: formatMoney(_amount),
            size: 18,
            style: AppText.display.copyWith(fontSize: 22),
          ),
        ],
      ),
    );
  }
}

/// A labelled switch with an explanation under it.
class WizardToggleRow extends StatelessWidget {
  const WizardToggleRow({
    super.key,
    required this._title,
    required this._description,
    required this._value,
    required this._onChanged,
  });

  final String _title;
  final String _description;
  final bool _value;
  final ValueChanged<bool> _onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(_title, style: AppText.bodyBold),
                const SizedBox(height: 3),
                Text(_description, style: AppText.captionFaint),
              ],
            ),
          ),
          MiniSwitch(value: _value, onChanged: _onChanged),
        ],
      ),
    );
  }
}

/// A quiet explanatory panel.
///
/// With [_linkLabel] and [_onLink] the description ends in a link, the way the
/// mockup ends the recording note in "How it works".
class WizardNote extends StatelessWidget {
  const WizardNote({
    super.key,
    required this._title,
    required this._description,
    this._linkLabel,
    this._onLink,
  });

  final String _title;
  final String _description;
  final String? _linkLabel;
  final VoidCallback? _onLink;

  @override
  Widget build(BuildContext context) {
    final linkLabel = _linkLabel;
    final onLink = _onLink;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          if (_title.isNotEmpty) ...[
            Text(_title, style: AppText.bodyBold),
            const SizedBox(height: 4),
          ],
          Text.rich(
            TextSpan(
              text: _description,
              children: [
                if (linkLabel != null && onLink != null) ...[
                  const TextSpan(text: ' '),
                  WidgetSpan(
                    alignment: .baseline,
                    baseline: .alphabetic,
                    child: InkWell(
                      onTap: onLink,
                      child: Text(
                        linkLabel,
                        style: AppText.captionStrong.copyWith(
                          color: Palette.yellow,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            style: AppText.captionFaint,
          ),
        ],
      ),
    );
  }
}

/// One line of the review summary.
class WizardReviewRow extends StatelessWidget {
  const WizardReviewRow({
    super.key,
    required this._label,
    required this._value,
    this._isEmphasised = false,
  });

  final String _label;
  final String _value;
  final bool _isEmphasised;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          SizedBox(
            width: 140,
            child: Text(_label, style: AppText.captionFaint),
          ),
          Expanded(
            child: Text(
              _value,
              style: _isEmphasised
                  ? AppText.bodyBold.copyWith(color: Palette.yellow)
                  : AppText.body,
            ),
          ),
        ],
      ),
    );
  }
}

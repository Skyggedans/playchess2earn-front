import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The small caps label that heads each create-game field block.
///
/// [info] draws the mockup's `.q` marker after the text (`design/home-form.jsx`
/// puts one on time control, fair play and opponent rating). There it is inert
/// decoration; here it carries the explanation as a tooltip, because a mark
/// that looks like it offers help and offers none is worse than no mark.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this._text, {super.key, this._padded = true, this._info});

  final String _text;
  final bool _padded;
  final String? _info;

  @override
  Widget build(BuildContext context) {
    final label = Text(_text, style: AppText.fieldLabel);

    return Padding(
      padding: EdgeInsets.only(bottom: _padded ? 9 : 0),
      child: _info == null
          ? label
          : Row(
              mainAxisSize: .min,
              children: [
                label,
                const SizedBox(width: 7),
                _InfoMark(message: _info),
              ],
            ),
    );
  }
}

/// `.cg-field-label .q` — a 15px disc with an italic `i`.
class _InfoMark extends StatelessWidget {
  const _InfoMark({required this._message});

  final String _message;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: _message,
      triggerMode: .tap,
      child: Container(
        width: 15,
        height: 15,
        alignment: .center,
        decoration: const BoxDecoration(
          color: Palette.navy3,
          shape: .circle,
        ),
        child: Text(
          'i',
          style: AppText.badge.copyWith(
            color: Palette.inkDim,
            fontStyle: .italic,
          ),
        ),
      ),
    );
  }
}

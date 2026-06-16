import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The small caps label that heads each create-game field block.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this._text, {super.key, this._padded = true});

  final String _text;
  final bool _padded;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: _padded ? 9 : 0),
      child: Text(_text, style: AppText.fieldLabel),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The small caps label that heads each create-game field block.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.padded = true});

  final String text;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: padded ? 9 : 0),
      child: Text(text, style: AppText.fieldLabel),
    );
  }
}

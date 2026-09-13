import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The promo code, drawn as the design's dashed chip.
class DottedCodeChip extends StatelessWidget {
  const DottedCodeChip({super.key, required this.code, required this.tone});

  final String code;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: AppRadii.brSm,
        border: Border.all(color: tone.withValues(alpha: 0.55)),
      ),
      child: Text(
        code,
        textAlign: .center,
        style: AppText.bodyBold.copyWith(color: tone, letterSpacing: 1.5),
      ),
    );
  }
}

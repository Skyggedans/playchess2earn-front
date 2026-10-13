import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// A count and its label — the dashboard's cell.
///
/// Not [CampaignFigure]: that one is money and draws a coin.
class ReachFigure extends StatelessWidget {
  const ReachFigure({
    super.key,
    required this.value,
    required this.label,
    this.valueKey,
  });

  final String value;
  final String label;

  /// Set on the figure's own `Text`, for a test that reads the number back.
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 128,
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          FittedBox(
            fit: .scaleDown,
            alignment: .centerLeft,
            child: Text(
              value,
              key: valueKey,
              style: AppText.h2.copyWith(color: Palette.yellow),
            ),
          ),
          const SizedBox(height: 4),
          Text(label.toUpperCase(), style: AppText.label),
        ],
      ),
    );
  }
}

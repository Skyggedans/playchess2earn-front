import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// One of a campaign's money figures, under its own label.
///
/// Shared by the list row and the detail screen so the same number is never
/// rounded one way in one place and another way in the other.
class CampaignFigure extends StatelessWidget {
  const CampaignFigure({
    super.key,
    required this._label,
    required this._amount,
    this._tone,
  });

  final String _label;
  final double _amount;
  final Color? _tone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        CoinAmount(amount: formatSponsorMoney(_amount), size: 13, color: _tone),
        const SizedBox(height: 2),
        Text(_label.toUpperCase(), style: AppText.label),
      ],
    );
  }
}

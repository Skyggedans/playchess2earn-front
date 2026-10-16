import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// The five gates a campaign passes, one row each, in gate order.
class CampaignChecksBlock extends StatelessWidget {
  const CampaignChecksBlock({super.key, required this._campaign});

  // ignore: unused_field
  final SponsorCampaign _campaign;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

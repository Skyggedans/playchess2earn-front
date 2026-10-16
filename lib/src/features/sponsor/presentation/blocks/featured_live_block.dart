import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// The brand's running arena, featured above the list.
class FeaturedLiveBlock extends StatelessWidget {
  const FeaturedLiveBlock({
    super.key,
    required this.live,
    required this.slug,
    required this.accent,
  });

  final List<SponsorEvent> live;
  final String slug;
  final String accent;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

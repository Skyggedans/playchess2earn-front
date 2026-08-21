import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/responsible/integration/section.dart';

/// Settings → Responsible play.
///
/// A host, not a section: limits, timeouts and self-exclusion are a domain of
/// their own — with their own API, their own enforcement and consumers in the
/// wallet and the create-game form — so they live in the `responsible` feature
/// and this page merely gives them a place to appear.
class ResponsiblePlaySection extends StatelessWidget {
  const ResponsiblePlaySection({super.key});

  @override
  Widget build(BuildContext context) {
    return const ResponsiblePlayView();
  }
}

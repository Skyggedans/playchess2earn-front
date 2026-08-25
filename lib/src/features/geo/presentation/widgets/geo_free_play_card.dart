import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The limited-time free-play offer (mockup `.free-card`), and the only way
/// past the wall for a region that may still play for nothing.
class GeoFreePlayCard extends StatelessWidget {
  const GeoFreePlayCard({super.key, required this.onPlayFree});

  final VoidCallback onPlayFree;

  @override
  Widget build(BuildContext context) {
    final t = context.t.geo.free;

    final text = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Pill(child: Text(t.pill)),
        const SizedBox(height: 7),
        Text(t.title, style: AppText.bodyBold.copyWith(fontSize: 15)),
        const SizedBox(height: 4),
        Text(
          t.body,
          style: AppText.bodyDim.copyWith(fontSize: 12.5, height: 1.5),
        ),
      ],
    );

    final action = GhostButton(
      onPressed: onPlayFree,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      child: Text(t.cta, style: AppText.actionStrong),
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 470),
      child: Container(
        margin: const EdgeInsets.only(top: 30),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brXl,
          border: Border.all(color: Palette.line),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Below the mockup's phone breakpoint the row stacks and the button
            // goes full width, rather than squeezing the copy to a sliver.
            if (constraints.isNarrowerThan(Breakpoints.tinyPhone)) {
              return Column(
                crossAxisAlignment: .stretch,
                mainAxisSize: .min,
                children: [text, const SizedBox(height: 14), action],
              );
            }

            return Row(
              children: [
                Expanded(child: text),
                const SizedBox(width: 16),
                action,
              ],
            );
          },
        ),
      ),
    );
  }
}

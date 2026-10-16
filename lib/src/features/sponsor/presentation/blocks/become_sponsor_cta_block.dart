import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// How the sales line is laid out: stacked for a narrow column, or across the
/// width of the page with the action at the end.
enum BecomeSponsorCtaVariant { column, wide }

/// "Want your brand here?" — the page's one sales line.
class BecomeSponsorCtaBlock extends StatelessWidget {
  const BecomeSponsorCtaBlock({
    super.key,
    required this.entryPrice,
    required this.onPressed,
    this.variant = .column,
  });

  final BecomeSponsorCtaVariant variant;

  /// The same figure the hero quotes; null words the line without one.
  final double? entryPrice;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.cta;
    final price = entryPrice;

    final body = Text(
      price == null
          ? t.bodyNoAmount
          : t.body(amount: '◎${formatSponsorMoney(price)}'),
      style: AppText.caption,
    );

    final action = GoldButton(onPressed: onPressed, child: Text(t.action));

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      color: Palette.navy2,
      child: switch (variant) {
        .column => Column(
          crossAxisAlignment: .start,
          mainAxisSize: .min,
          children: [
            Text(t.title, style: AppText.h2),
            const SizedBox(height: 8),
            body,
            const SizedBox(height: 14),
            action,
          ],
        ),
        .wide => Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(t.title, style: AppText.h2),
                  const SizedBox(height: 8),
                  body,
                ],
              ),
            ),
            const SizedBox(width: 24),
            action,
          ],
        ),
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Where a campaign's budget stands, as one bar the width of what was promised.
///
/// Four segments, because the entity keeps four figures apart rather than
/// netting them: what reached a winner, what came back, what is still held
/// against an event that has not settled, and what was never committed at all.
/// The bar exists to make that separation obvious — a single "spent" number
/// answers none of the questions a brand reconciles against.
class CampaignBudgetBar extends StatelessWidget {
  const CampaignBudgetBar({
    super.key,
    required this._budget,
    required this._committed,
    required this._spent,
    required this._refunded,
  });

  final double _budget;
  final double _committed;
  final double _spent;
  final double _refunded;

  @override
  Widget build(BuildContext context) {
    // Still held: committed to events, less whatever has already resolved one
    // way or the other. Floored, because a settlement can round.
    final held = (_committed - _spent - _refunded).clamp(0.0, _committed);
    final free = (_budget - _committed).clamp(0.0, _budget);

    // A budget of nothing has no proportions to draw; an empty track says that
    // more honestly than four zero-width slivers would.
    final segments = _budget <= 0
        ? const <(double, Color)>[]
        : <(double, Color)>[
            (_spent, Palette.green),
            (_refunded, Palette.inkDim),
            (held, Palette.yellow),
            (free, Palette.navy3),
          ];

    return ClipRRect(
      borderRadius: AppRadii.brSm,
      child: SizedBox(
        height: 12,
        child: segments.isEmpty
            ? const ColoredBox(color: Palette.navy3)
            // Stretched, not centred. A `ColoredBox` with no child takes the
            // smallest height its constraints allow, and a Row hands its
            // children loose ones — so the default alignment collapses every
            // segment to zero and draws a bar nobody can see.
            : Row(
                crossAxisAlignment: .stretch,
                children: segments
                    .where((segment) => segment.$1 > 0)
                    .map(
                      (segment) => Expanded(
                        // Flex is an int, so the amounts are scaled before they
                        // are handed over; cents would otherwise all collapse
                        // to the same width.
                        flex: (segment.$1 * 100).round().clamp(1, 1 << 30),
                        child: ColoredBox(color: segment.$2),
                      ),
                    )
                    .toList(),
              ),
      ),
    );
  }
}

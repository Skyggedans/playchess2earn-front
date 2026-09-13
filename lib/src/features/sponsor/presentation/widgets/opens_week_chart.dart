import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Seven days of page opens, oldest first.
///
/// Bars rather than a line, and every day drawn even when it is empty: a chart
/// that skips a quiet day tells a lie about which day was which. The zeroes
/// are filled server-side for the same reason.
class OpensWeekChart extends StatelessWidget {
  const OpensWeekChart({super.key, required this.opens});

  final List<int> opens;

  @override
  Widget build(BuildContext context) {
    final peak = opens.fold(0, (highest, day) => day > highest ? day : highest);

    return SizedBox(
      height: 46,
      child: Row(
        crossAxisAlignment: .end,
        children: opens
            .map(
              (day) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Container(
                    // A day with nothing in it still gets a sliver, so the
                    // seven days read as seven days rather than as four.
                    height: peak == 0 ? 2 : 2 + 42 * (day / peak),
                    decoration: BoxDecoration(
                      color: day == 0
                          ? Palette.line
                          : Palette.yellow.withValues(alpha: 0.75),
                      borderRadius: AppRadii.brSm,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

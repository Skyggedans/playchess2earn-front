import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// What no mission will ever be bought for, and why.
///
/// One list for the showcase and for the dialog a brand buys a mission in, so
/// the promise is worded once: a mission may reward showing up, watching,
/// solving or opting in — never what happens on the board.
class MissionBanList extends StatelessWidget {
  const MissionBanList({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.catalog;

    final bans = [
      (t.ban1, t.ban1Why),
      (t.ban2, t.ban2Why),
      (t.ban3, t.ban3Why),
    ];

    return Column(
      key: E2eKeys.sponsorBanList,
      crossAxisAlignment: .stretch,
      children: [
        Text(
          t.banHead,
          style: AppText.statusLabel.copyWith(
            color: Palette.red,
            fontWeight: FontWeight.w900,
            letterSpacing: .6,
          ),
        ),
        const SizedBox(height: 9),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.isNarrowerThan(Breakpoints.phone)
                ? 1
                : 3;

            final width =
                (constraints.maxWidth - _gap * (columns - 1)) / columns;

            return Wrap(
              spacing: _gap,
              runSpacing: _gap,
              children: [
                for (final (title, why) in bans)
                  SizedBox(
                    width: width,
                    child: _Ban(title: title, why: why),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  static const double _gap = 10;
}

class _Ban extends StatelessWidget {
  const _Ban({required this.title, required this.why});

  final String title;
  final String why;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Palette.redFill12,
        border: Border.all(color: Palette.redBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(title, style: AppText.bodyBold),
            const SizedBox(height: 4),
            Text(why, style: AppText.captionFaint),
          ],
        ),
      ),
    );
  }
}

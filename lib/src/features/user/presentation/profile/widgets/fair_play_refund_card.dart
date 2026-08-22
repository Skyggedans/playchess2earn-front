import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';

/// The mockup's `FpbFairplayCard`: a game a Tribunal put right, slotted into the
/// history under the row it belongs to.
///
/// It exists because the money arrives silently. A refund lands weeks after a
/// game the player had written off, and without this the balance simply changes
/// — the notification says what happened once, and this is where it stays said.
///
/// Nothing here is an action. Everything it describes has already happened,
/// which is the whole point of the copy: no form to fill, no ticket to open.
class FairPlayRefundCard extends StatelessWidget {
  const FairPlayRefundCard({super.key, required this.refund});

  final FairPlayRefundRow refund;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.games.fairPlay;
    final restored = refund.ratingRestored;

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Palette.greenFill16,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.green.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Wrap(
            crossAxisAlignment: .center,
            spacing: 10,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: const BoxDecoration(
                  color: Palette.greenFill16,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                child: Text(
                  t.badge.toUpperCase(),
                  style: AppText.statusLabel.copyWith(color: Palette.green),
                ),
              ),
              Text(
                t.caseRef(id: refund.caseId),
                style: AppText.captionStrong.copyWith(color: Palette.inkDim),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            t.lead,
            style: AppText.bodyDim.copyWith(fontSize: 13.5, height: 1.55),
          ),
          const SizedBox(height: 10),
          _Line(text: t.money(amount: refund.amount.toStringAsFixed(2))),
          // Only when there were points to give back. A casual game, or one
          // with no rating history behind it, gets the money and no claim about
          // a rating that never moved.
          ?switch (restored) {
            final points? => _Line(text: t.rating(points: points)),
            _ => null,
          },
          _Line(text: t.archive),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.check_circle_outline,
              size: 15,
              color: Palette.green,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: AppText.caption.copyWith(fontSize: 13, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

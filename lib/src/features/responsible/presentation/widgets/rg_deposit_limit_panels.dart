import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_format.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_usage_bar.dart';

/// What the deposit form draws when the player has set themselves a cap.
///
/// Takes plain figures rather than a wallet entity, so the responsible feature
/// never has to know what a deposit address is.
class RgDepositUsage extends StatelessWidget {
  const RgDepositUsage({
    super.key,
    required this.period,
    required this.capUsd,
    required this.usedUsd,
    required this.remainingUsd,
  });

  /// `DAY`, `WEEK` or `MONTH`.
  final String period;
  final double capUsd;
  final double usedUsd;
  final double remainingUsd;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.deposit;
    final usage = capUsd <= 0 ? 0.0 : (usedUsd / capUsd).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        RgUsageBar(usage: usage, isHot: usage >= 0.85),
        const SizedBox(height: 6),
        Text(
          // Which window is binding is the server's call, so the sentence
          // follows it rather than assuming "today".
          switch (period) {
            'WEEK' => t.usageWeekly(
              used: rgAmount(usedUsd),
              cap: rgAmount(capUsd),
              left: rgAmount(remainingUsd),
            ),
            'MONTH' => t.usageMonthly(
              used: rgAmount(usedUsd),
              cap: rgAmount(capUsd),
              left: rgAmount(remainingUsd),
            ),
            _ => t.usage(
              used: rgAmount(usedUsd),
              cap: rgAmount(capUsd),
              left: rgAmount(remainingUsd),
            ),
          },
          style: AppText.caption.copyWith(color: Palette.inkDim),
        ),
      ],
    );
  }
}

/// Typing more than what is left (mockup `.rp-banner.over`).
///
/// Offers the remainder rather than only refusing: the player asked to deposit,
/// and the largest amount they can is the one useful thing to say.
class RgDepositOverBanner extends StatelessWidget {
  const RgDepositOverBanner({
    super.key,
    required this.remainingUsd,
    required this.onUseRemainder,
  });

  final double remainingUsd;
  final VoidCallback onUseRemainder;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.deposit;

    return RgNoticeBox(
      icon: Icons.shield_outlined,
      tone: .danger,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            t.over(left: rgAmount(remainingUsd)),
            style: AppText.caption.copyWith(color: Palette.ink, height: 1.45),
          ),
          const SizedBox(height: 8),
          GhostButton(
            onPressed: onUseRemainder,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text(
              t.makeIt(amount: rgAmount(remainingUsd)),
              style: AppText.captionStrong,
            ),
          ),
        ],
      ),
    );
  }
}

/// Nothing left in the window (mockup `.rg-reach`).
class RgDepositReachedPanel extends StatelessWidget {
  const RgDepositReachedPanel({
    super.key,
    required this.capUsd,
    required this.usedUsd,
    required this.resetsAt,
    required this.setAt,
    required this.onReviewLimits,
  });

  final double capUsd;
  final double usedUsd;
  final DateTime resetsAt;

  /// When the player set this limit, or null from a server that did not say.
  final DateTime? setAt;

  final VoidCallback onReviewLimits;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.deposit;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.redFill16,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.redBorder),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 16,
                color: Palette.redSoft,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.reachedTitle,
                  style: AppText.bodyStrong.copyWith(color: Palette.redSoft),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            t.reachedBody(
              used: rgAmount(usedUsd),
              cap: rgAmount(capUsd),
              left: rgTimeLeft(resetsAt.difference(DateTime.now())),
            ),
            style: AppText.caption.copyWith(
              color: Palette.inkDim,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            // The footnote already says "you set this limit yourself"; the date
            // is the half of that sentence the panel used to leave out.
            setAt == null
                ? t.reachedNote
                : '${t.reachedNote} ${t.setOn(date: rgDate(setAt!))}',
            style: AppText.caption.copyWith(
              color: Palette.inkFaint,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          GhostButton(
            expand: true,
            onPressed: onReviewLimits,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Text(t.reviewLimits, style: AppText.captionStrong),
          ),
        ],
      ),
    );
  }
}

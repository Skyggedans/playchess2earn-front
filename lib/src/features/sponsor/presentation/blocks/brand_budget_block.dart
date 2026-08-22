import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// What the brand's money is doing.
///
/// The card names the human whose balance is carrying it, and says plainly that
/// there is no company pool. The design draws one; there isn't one, because
/// escrow lives on a user balance and inventing a second custody ledger would
/// mean the platform no longer has a single answer to "how much do we hold".
/// Drawing a pool that does not exist would misdescribe whose money is at risk.
class BrandBudgetBlock extends StatelessWidget {
  const BrandBudgetBlock({super.key, required this.budget});

  final BrandBudget budget;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.budget;
    final heldBy = budget.heldBy;

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(t.title, style: AppText.h2),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Figure(
                  label: t.reserved,
                  amount: budget.reserved,
                  tone: Palette.yellow,
                ),
              ),
              Expanded(
                child: _Figure(
                  label: t.spent,
                  amount: budget.spent,
                  tone: Palette.green,
                ),
              ),
              Expanded(
                child: _Figure(
                  label: t.refunded,
                  amount: budget.refunded,
                  tone: Palette.inkDim,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            heldBy == null ? t.heldByNobody : t.heldBy(nickname: heldBy),
            style: AppText.captionStrong,
          ),
          const SizedBox(height: 6),
          Text(t.explainer, style: AppText.captionFaint),
          if (budget.maxEventBoost > 0) ...[
            const SizedBox(height: 10),
            Text(
              t.perEvent(
                min: formatSponsorMoney(budget.minEventBoost),
                max: formatSponsorMoney(budget.maxEventBoost),
              ),
              style: AppText.captionFaint,
            ),
          ],
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.amount,
    required this.tone,
  });

  final String label;
  final double amount;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        FittedBox(
          fit: .scaleDown,
          alignment: .centerLeft,
          child: CoinAmount(
            amount: formatSponsorMoney(amount),
            size: 16,
            style: AppText.h2.copyWith(color: tone),
          ),
        ),
        const SizedBox(height: 4),
        Text(label.toUpperCase(), style: AppText.label),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Step 2 — a plain explainer of the stake → escrow → payout flow (mockup
/// `StepMoney`). Informational only; nothing is persisted here.
class StepMoney extends StatelessWidget {
  const StepMoney({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.money;

    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(t.title, style: AppText.h3),
        const SizedBox(height: 8),
        Text(t.subtitle, style: AppText.bodyDim),
        const SizedBox(height: 24),
        _MoneyNode(tag: t.stakeTag, amount: t.stakeAmount, sub: t.stakeSub),
        const _FlowArrow(),
        _MoneyNode(
          tag: t.escrowTag,
          amount: t.escrowAmount,
          sub: t.escrowSub,
          isEscrow: true,
        ),
        const _FlowArrow(),
        _MoneyNode(
          tag: t.payoutTag,
          amount: t.payoutAmount,
          sub: t.payoutSub,
          fee: t.payoutFee,
        ),
        const SizedBox(height: 24),
        _Point(icon: Icons.autorenew, text: t.pointDraw),
        _Point(icon: Icons.bolt, text: t.pointWithdraw),
        _Point(icon: Icons.shield_outlined, text: t.pointEscrow),
      ],
    );
  }
}

class _MoneyNode extends StatelessWidget {
  const _MoneyNode({
    required this.tag,
    required this.amount,
    required this.sub,
    this.fee,
    this.isEscrow = false,
  });

  final String tag;
  final String amount;
  final String sub;
  final String? fee;
  final bool isEscrow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isEscrow ? Palette.yellowFill08 : Palette.navy2,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: isEscrow ? Palette.lineStrong : Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              if (isEscrow) ...[
                const Icon(Icons.lock_outline, size: 16, color: Palette.yellow),
                const SizedBox(width: 6),
              ],
              Text(tag, style: AppText.label),
            ],
          ),
          const SizedBox(height: 6),
          Text(amount, style: AppText.h3),
          const SizedBox(height: 4),
          Text(sub, style: AppText.caption),
          if (fee != null) ...[
            const SizedBox(height: 6),
            Text(
              fee!,
              style: AppText.caption.copyWith(color: Palette.inkFaint),
            ),
          ],
        ],
      ),
    );
  }
}

class _FlowArrow extends StatelessWidget {
  const _FlowArrow();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Icon(Icons.arrow_downward, size: 18, color: Palette.inkFaint),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Icon(icon, size: 18, color: Palette.yellow),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppText.caption)),
        ],
      ),
    );
  }
}

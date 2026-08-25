import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/widgets/onb_step_header.dart';

/// Two panes of money copy need more than a phone and less than a tablet —
/// a rung of its own, between `Breakpoints.smallPhone` and `.phone`.
const double _sideBySideWidth = 640;

/// Step 2 — a plain explainer of the stake → escrow → payout flow (mockup
/// `StepMoney`). Informational only; nothing is persisted here.
class StepMoney extends StatelessWidget {
  const StepMoney({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.money;

    return Column(
      children: [
        OnbStepHeader(title: t.title, subtitle: t.subtitle),
        const _MoneyFlow(),
        const SizedBox(height: 22),
        _MoneyPoints(
          draw: t.pointDraw,
          withdraw: t.pointWithdraw,
          escrow: t.pointEscrow,
        ),
      ],
    );
  }
}

class _MoneyFlow extends StatelessWidget {
  const _MoneyFlow();

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.money;

    final stake = _MoneyNode(
      tag: t.stakeTag,
      amount: t.stakeAmount,
      sub: t.stakeSub,
    );

    final escrow = _MoneyNode(
      tag: t.escrowTag,
      amount: t.escrowAmount,
      sub: t.escrowSub,
      isEscrow: true,
    );

    final payout = _MoneyNode(
      tag: t.payoutTag,
      amount: t.payoutAmount,
      sub: t.payoutSub,
      fee: t.payoutFee,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _sideBySideWidth;

        if (!isWide) {
          return Column(
            children: [
              stake,
              const _FlowArrow(isVertical: true),
              escrow,
              const _FlowArrow(isVertical: true),
              payout,
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              Expanded(child: stake),
              const _FlowArrow(isVertical: false),
              Expanded(child: escrow),
              const _FlowArrow(isVertical: false),
              Expanded(child: payout),
            ],
          ),
        );
      },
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
    final onAmber = Palette.onPrimary;

    final tagColor = isEscrow
        ? onAmber.withValues(alpha: 0.65)
        : Palette.inkFaint;
    final amountColor = isEscrow ? onAmber : Palette.ink;
    final subColor = isEscrow ? onAmber.withValues(alpha: 0.8) : Palette.inkDim;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: isEscrow ? null : Palette.navy2,
        gradient: isEscrow ? amberDiagonalGradient : null,
        borderRadius: AppRadii.brLg,
        border: isEscrow ? null : Border.all(color: Palette.line),
        boxShadow: isEscrow ? primaryShadow : null,
      ),
      child: Column(
        crossAxisAlignment: .center,
        children: [
          if (isEscrow) ...[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: onAmber.withValues(alpha: 0.12),
                borderRadius: AppRadii.brSm,
              ),
              child: Icon(Icons.lock_outline, size: 16, color: onAmber),
            ),
            const SizedBox(height: 6),
          ],
          Text(
            tag.toUpperCase(),
            textAlign: .center,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
              color: tagColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            amount,
            textAlign: .center,
            style: AppText.display.copyWith(fontSize: 30, color: amountColor),
          ),
          const SizedBox(height: 5),
          Text(
            sub,
            textAlign: .center,
            style: AppText.caption.copyWith(
              fontSize: 12,
              height: 1.45,
              color: subColor,
            ),
          ),
          if (fee case final fee?) ...[
            const SizedBox(height: 7),
            Text(
              fee,
              textAlign: .center,
              style: AppText.captionFaint.copyWith(fontSize: 11.5),
            ),
          ],
        ],
      ),
    );
  }
}

class _FlowArrow extends StatelessWidget {
  const _FlowArrow({required this.isVertical});

  final bool isVertical;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isVertical ? 0 : 6,
        vertical: isVertical ? 8 : 0,
      ),
      child: Icon(
        isVertical ? Icons.arrow_downward : Icons.arrow_forward,
        size: 22,
        color: Palette.yellow,
      ),
    );
  }
}

class _MoneyPoints extends StatelessWidget {
  const _MoneyPoints({
    required this.draw,
    required this.withdraw,
    required this.escrow,
  });

  final String draw;
  final String withdraw;
  final String escrow;

  @override
  Widget build(BuildContext context) {
    final points = [
      (icon: Icons.autorenew, text: draw),
      (icon: Icons.bolt, text: withdraw),
      (icon: Icons.shield_outlined, text: escrow),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _sideBySideWidth;

        if (!isWide) {
          return Column(
            children: [
              for (final (i, point) in points.indexed)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
                  child: _Point(icon: point.icon, text: point.text),
                ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: .start,
          children: [
            for (final (i, point) in points.indexed)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : 12),
                  child: _Point(icon: point.icon, text: point.text),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: .start,
      children: [
        Icon(icon, size: 16, color: Palette.yellow),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppText.caption.copyWith(fontSize: 12.5, height: 1.5),
          ),
        ),
      ],
    );
  }
}

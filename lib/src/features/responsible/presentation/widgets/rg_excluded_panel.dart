import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_format.dart';

/// What a self-excluded player sees instead of the five cards (mockup
/// `RgExcludedPanel`).
///
/// Replaces the section, not the app: withdrawals, casual chess and watching
/// all stay open, and walling those off would turn a decision about money into
/// a lockout.
class RgExcludedPanel extends StatelessWidget {
  const RgExcludedPanel({
    super.key,
    required this.activeBreak,
    required this.onRequestReopen,
    required this.onWriteToSupport,
  });

  final ResponsibleBreak activeBreak;
  final VoidCallback onRequestReopen;
  final VoidCallback onWriteToSupport;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.excluded;
    final endsAt = activeBreak.endsAt;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.redBorder),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          const _Shield(),
          const SizedBox(height: 16),
          Text(
            endsAt == null
                ? t.titlePermanent
                : t.titleUntil(date: rgDate(endsAt)),
            textAlign: .center,
            style: AppText.h2,
          ),
          const SizedBox(height: 6),
          Text(
            t.sub(date: rgDate(activeBreak.startedAt)),
            textAlign: .center,
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
          const SizedBox(height: 20),
          _Row(icon: Icons.check_rounded, child: _balance(context)),
          const SizedBox(height: 12),
          _Row(icon: Icons.schedule_rounded, child: _comingBack(context)),
          const SizedBox(height: 12),
          _Row(
            icon: Icons.favorite_border_rounded,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: t.supportStrong, style: AppText.captionStrong),
                  TextSpan(text: t.support),
                ],
              ),
              style: AppText.caption.copyWith(
                color: Palette.inkDim,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            alignment: .center,
            spacing: 10,
            runSpacing: 10,
            children: [
              if (activeBreak.canRequestReopen)
                GhostButton(
                  onPressed: onRequestReopen,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Text(t.requestReopen, style: AppText.captionStrong),
                ),
              GhostButton(
                onPressed: onWriteToSupport,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Text(t.writeToSupport, style: AppText.captionStrong),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// What actually became of the money — sent, or held, and why.
  ///
  /// The design draws only the happy path. Three of the four outcomes say the
  /// balance is still here, and saying so plainly beats a promise that quietly
  /// did not happen.
  Widget _balance(BuildContext context) {
    final t = context.t.responsible.excluded;
    final amount = activeBreak.payoutAmountUsd;
    final formatted = amount == null ? '—' : rgAmount(amount);

    final (strong, rest) = switch (activeBreak.payoutState) {
      .filed => (t.balanceReturnedStrong, t.balanceReturned(amount: formatted)),
      .noDestination => (
        t.balanceHeldStrong,
        t.balanceNoDestination(amount: formatted),
      ),
      .belowMinimum => (
        t.balanceHeldStrong,
        t.balanceBelowMinimum(amount: formatted),
      ),
      _ => (t.balanceHeldStrong, t.balanceNoDestination(amount: formatted)),
    };

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: strong, style: AppText.captionStrong),
          TextSpan(text: rest),
        ],
      ),
      style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
    );
  }

  Widget _comingBack(BuildContext context) {
    final t = context.t.responsible.excluded;
    final requested = activeBreak.reopenEffectiveAt;
    final from = activeBreak.reopenableFrom;

    if (requested != null) {
      return Text(
        t.reopenRequested(date: rgDate(requested, withTime: true)),
        style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
      );
    }

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: t.comingBackStrong, style: AppText.captionStrong),
          TextSpan(
            text: from == null
                ? t.comingBackNever
                : t.comingBack(date: rgDate(from)),
          ),
        ],
      ),
      style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
    );
  }
}

class _Shield extends StatelessWidget {
  const _Shield();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 56,
        height: 56,
        decoration: const BoxDecoration(
          color: Palette.redFill16,
          shape: .circle,
        ),
        child: const Icon(
          Icons.shield_outlined,
          size: 26,
          color: Palette.redSoft,
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.child});

  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: .start,
      children: [
        Icon(icon, size: 16, color: Palette.yellow),
        const SizedBox(width: 10),
        Expanded(child: child),
      ],
    );
  }
}

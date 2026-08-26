import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/integration/widgets.dart';

/// The header wallet pill: coin, spendable balance, a lock badge when money is
/// staked, and a gold "+" — all one target that opens the balance popover.
///
/// The whole pill rather than only the "+": the pill is the wallet's front
/// door, and the popover is where both money actions and the three buckets
/// live, so one tap answers "how much do I have" as well as "let me top up".
class BalancePill extends HookConsumerWidget {
  const BalancePill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useOverlayPortalController();
    final groupId = useMemoized(Object.new);

    final balance = ref.watch(walletBalanceProvider).asData?.value;
    final available = balance?.availableUsd;
    final escrow = balance?.escrowUsd ?? 0;

    final label = available == null ? '—' : available.toStringAsFixed(2);

    return Center(
      child: RawFlexDropDown(
        controller: controller,
        targetAnchor: Alignment.bottomRight,
        // The popover hangs from the pill's right edge, so it stays inside the
        // window on the one side of the screen the header pill lives on.
        offset: Offset(-balancePopoverWidth(context), 8),
        buttonBuilder: (context, onTap) => TapRegion(
          groupId: groupId,
          child: _PillBody(label: label, escrowUsd: escrow, onTap: onTap),
        ),
        menuBuilder: (context, _) => TapRegion(
          groupId: groupId,
          onTapOutside: (_) => controller.hide(),
          child: BalancePopover(onDismiss: controller.hide),
        ),
      ),
    );
  }
}

/// The pill itself, with no behaviour of its own.
class _PillBody extends StatelessWidget {
  const _PillBody({
    required this.label,
    required this.escrowUsd,
    required this.onTap,
  });

  final String label;
  final double escrowUsd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.navy3,
      shape: const StadiumBorder(side: BorderSide(color: Palette.lineStrong)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        hoverColor: Palette.navy4,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 5, 4),
          child: Row(
            mainAxisSize: .min,
            spacing: 10,
            children: [
              CoinAmount(amount: label, size: 15),
              if (escrowUsd > 0) _EscrowBadge(amountUsd: escrowUsd),
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: .circle,
                  gradient: primaryGradient,
                ),
                child: const Icon(
                  Icons.add,
                  size: 16,
                  color: Palette.onPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A lock and an amount: money that is real but not spendable right now.
///
/// It sits in the header because a player who cannot cover a stake deserves to
/// know their money is in a game rather than missing.
class _EscrowBadge extends StatelessWidget {
  const _EscrowBadge({required this.amountUsd});

  final double amountUsd;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 3,
      children: [
        const Icon(Icons.lock_outline, size: 11, color: Palette.inkDim),
        Text(
          amountUsd.toStringAsFixed(2),
          style: AppText.captionStrong.copyWith(color: Palette.inkDim),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/integration/widgets.dart';

/// The header wallet pill: coin, spendable balance, a lock badge when money is
/// staked, and — above the phone rung, where the bar can afford it — a gold
/// "+". All one target, which opens the balance popover.
///
/// The whole pill rather than only the "+": the pill is the wallet's front
/// door, and the popover is where both money actions and the three buckets
/// live, so one tap answers "how much do I have" as well as "let me top up".
/// That is also what lets a phone drop the glyph without dropping the action.
class BalancePill extends HookConsumerWidget {
  const BalancePill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useOverlayPortalController();
    final groupId = useMemoized(Object.new);
    final pillKey = useMemoized(GlobalKey.new);

    // How far left of the pill's right edge the popover hangs. Measured rather
    // than assumed: the pill sits at a different x on a phone than on a
    // desktop, and a fixed shift puts the popover off the side of the screen.
    final shift = useState(0.0);

    final balance = ref.watch(walletBalanceProvider).asData?.value;
    final available = balance?.availableUsd;

    // The badge shows whenever money is staked, on a phone too. It used to be
    // dropped below the small-phone rung because the header overflowed with
    // it — but the header overflowed without it as well; the room was found
    // by folding the icon row into the drawer (`MainScaffold`), not by hiding
    // the one figure a player who cannot cover a stake most needs.
    final escrow = balance?.escrowUsd ?? 0;

    final label = available == null ? '—' : available.toStringAsFixed(2);

    // The mockup's phone frame hugs the pill tighter (`frames.css`:
    // `6px 6px 6px 12px` against the desktop `14`).
    final isPhone = MediaQuery.sizeOf(context).width <= Breakpoints.phone;

    void alignPopover() {
      final box = pillKey.currentContext?.findRenderObject() as RenderBox?;

      if (box == null) return;

      final rightEdge = box.localToGlobal(Offset(box.size.width, 0)).dx;
      final width = balancePopoverWidth(context);
      final room = MediaQuery.sizeOf(context).width - width - 8;
      final left = (rightEdge - width).clamp(8.0, room < 8 ? 8.0 : room);

      shift.value = left - rightEdge;
    }

    return Center(
      child: RawFlexDropDown(
        controller: controller,
        targetAnchor: Alignment.bottomRight,
        // Hangs from the pill's right edge where there is room, and slides back
        // onto the screen where there is not.
        offset: Offset(shift.value, 8),
        buttonBuilder: (context, onTap) => TapRegion(
          groupId: groupId,
          child: _PillBody(
            key: pillKey,
            label: label,
            escrowUsd: escrow,
            isPhone: isPhone,
            onTap: () {
              alignPopover();
              onTap();
            },
          ),
        ),
        menuBuilder: (context, _) => TapRegion(
          groupId: groupId,
          onTapOutside: (_) => controller.hide(),
          // Escape closes it, the way the design's popover does — a surface
          // that opens over the page has to be dismissible without aiming.
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): controller.hide,
            },
            child: Focus(
              autofocus: true,
              child: BalancePopover(onDismiss: controller.hide),
            ),
          ),
        ),
      ),
    );
  }
}

/// The pill itself, with no behaviour of its own.
class _PillBody extends StatelessWidget {
  const _PillBody({
    super.key,
    required this.label,
    required this.escrowUsd,
    required this.isPhone,
    required this.onTap,
  });

  final String label;
  final double escrowUsd;
  final bool isPhone;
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
          padding: isPhone
              ? const EdgeInsetsDirectional.fromSTEB(12, 6, 6, 6)
              : const EdgeInsetsDirectional.fromSTEB(14, 4, 5, 4),
          child: Row(
            mainAxisSize: .min,
            // The mockup closes the gaps up on a phone too (`homepage.css`
            // ≤560: `gap: 7px`).
            spacing: isPhone ? 8 : 10,
            children: [
              CoinAmount(amount: label, size: 15),
              if (escrowUsd > 0) _EscrowBadge(amountUsd: escrowUsd),
              // No "+" on a phone. A deviation, and named as one: the mockups
              // carry `.bal-plus` at every width and only tighten the pill
              // around it. But the circle and the gap before it are 32 of the
              // logical px the app bar does not have — at 320 real the fixed
              // cluster came to 287 in a 267-wide header, and the brand mark
              // was being scaled to a degenerate zero to pay for it (EG-240).
              //
              // It is a signpost rather than the action: the whole pill is one
              // target and the popover behind it is where a top-up actually
              // happens, so dropping the glyph moves nothing further away than
              // one tap, which is where it already was.
              if (!isPhone)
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
          // The mockup's `.bal-locked` is 11px: a footnote to the balance, not
          // a second balance.
          style: AppText.captionStrong.copyWith(
            fontSize: 11,
            color: Palette.inkDim,
          ),
        ),
      ],
    );
  }
}

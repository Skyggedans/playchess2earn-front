import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/presentation/dialogs/close_account_dialog.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// What the card asks for, naming the money where it knows it.
///
/// Three sentences rather than one with a zero in it: a balance the page has
/// not fetched is not a balance of nothing, and "$0.00 must be withdrawn"
/// reads as permission to close an account that is still holding a stake.
/// Frozen money is called out separately because it cannot be withdrawn until
/// its games finish, which is the part that makes the wait make sense.
String _withdrawFirstDescription(BuildContext context, WalletBalance? balance) {
  final t = context.t.settings.danger;

  if (balance == null) return t.withdrawFirstDesc;

  final available = '\$${balance.availableUsd.toStringAsFixed(2)}';

  if (balance.escrowUsd <= 0) {
    return t.withdrawFirstDescAmount(balance: available);
  }

  return t.withdrawFirstDescFrozen(
    balance: available,
    frozen: '\$${balance.escrowUsd.toStringAsFixed(2)}',
  );
}

/// Settings → Close account: the red card with the balance reminder and the
/// destructive close action (wired to `DELETE /user/@me`).
class DangerSection extends ConsumerWidget {
  const DangerSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.danger;
    final balance = ref.watch(walletBalanceProvider).asData?.value;

    return SettingsCard(
      title: t.title,
      isDanger: true,
      children: [
        SettingsRow(
          label: t.withdrawFirst,
          description: _withdrawFirstDescription(context, balance),
          control: GhostButton(
            onPressed: () => const MyProfileTabRoute('balance').go(context),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(t.goToBalance, style: AppText.captionStrong),
          ),
        ),
        SettingsRow(
          label: t.close,
          description: t.closeDesc,
          hasDivider: false,
          control: GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => const CloseAccountDialog(),
            ),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: const BoxDecoration(
                  color: Palette.redFill16,
                  borderRadius: AppRadii.brMd,
                ),
                child: Text(
                  t.closeButton,
                  style: AppText.captionStrong.copyWith(color: Palette.red),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_dialog_shell.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_format.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_exclusion_card.dart';
import 'package:playchess2earn/src/features/settings/integration/widgets.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// The figures the balance bullet names, or nothing when the balance is not
/// known.
///
/// Each line is only drawn when there is something behind it: no frozen-stake
/// sentence when nothing is held, no outbound sentence when nothing is going
/// out. One game rather than "{count} games" gets its own string, as the rest
/// of the app does.
List<TextSpan> _moneySpans(BuildContext context, WalletBalance? balance) {
  if (balance == null) return const [];

  final t = context.t.responsible.exclusion;

  return [
    TextSpan(text: t.point2Available(amount: rgAmount(balance.availableUsd))),
    if (balance.escrowUsd > 0)
      TextSpan(
        text: balance.escrowStakeCount == 1
            ? t.point2EscrowOne(amount: rgAmount(balance.escrowUsd))
            : t.point2Escrow(
                amount: rgAmount(balance.escrowUsd),
                count: balance.escrowStakeCount,
              ),
      ),
    if (balance.pendingWithdrawalUsd > 0)
      TextSpan(
        text: t.point2Outbound(amount: rgAmount(balance.pendingWithdrawalUsd)),
      ),
  ];
}

/// What a self-exclusion asks for before it happens (mockup `RgExcludeDialog`).
///
/// Two locks, not one: the checkbox and a typed word. A single tap away from
/// something that cannot be undone is not a decision, it is an accident — and
/// the way out is offered right there, as a 30-day timeout that ends on its own.
///
/// Pops [RgExcludeResult] so the caller can tell "confirmed" from "they took
/// the timeout instead".
///
/// It names the money it is talking about. What it cannot name is the payout:
/// `payoutAmountUsd` only exists on a break that has already been created, and
/// even then `pending` means the answer has not come back — so this promises
/// no sum, timing or destination it cannot stand behind, and says instead what
/// the balance is today. A balance it could not read leaves the dialog usable
/// and silent about money: the figures improve the copy, they are not a
/// precondition for stopping.
class RgExcludeDialog extends HookConsumerWidget {
  const RgExcludeDialog({super.key, required this.months});

  /// Null = permanent.
  final int? months;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.responsible.exclusion;
    final isAcknowledged = useState(false);
    final typed = useTextEditingController();

    useListenable(typed);

    final isPermanent = months == null;
    final label = isPermanent
        ? ''
        : exclusionLabel(context, months!).toLowerCase();
    final isArmed =
        isAcknowledged.value &&
        typed.text.trim().toUpperCase() == t.confirmWord;

    final endsAt = months == null
        ? null
        : DateTime(
            DateTime.now().year,
            DateTime.now().month + months!,
            DateTime.now().day,
          );

    return RgDialogShell(
      isDanger: true,
      title: isPermanent ? t.dialogTitlePermanent : t.dialogTitle(label: label),
      subtitle: t.dialogSub,
      children: [
        RgBullet(
          isDanger: true,
          child: Text(
            endsAt == null
                ? t.point1Permanent
                : t.point1Ends(date: rgDate(endsAt)),
            style: _body,
          ),
        ),
        RgBullet(
          isDanger: true,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: t.point2Strong, style: AppText.captionStrong),
                TextSpan(text: t.point2),
                ..._moneySpans(context, ref.watch(walletBalanceProvider).value),
              ],
            ),
            style: _body,
          ),
        ),
        RgBullet(isDanger: true, child: Text(t.point3, style: _body)),
        RgBullet(isDanger: true, child: Text(t.point4, style: _body)),
        if (!isPermanent)
          RgBullet(
            isDanger: true,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: t.point5Strong, style: AppText.captionStrong),
                  TextSpan(text: t.point5),
                ],
              ),
              style: _body,
            ),
          ),
        const SizedBox(height: 8),
        RgAcknowledgeCheck(
          label: t.acknowledge,
          isChecked: isAcknowledged.value,
          onChanged: (value) => isAcknowledged.value = value,
        ),
        const SizedBox(height: 14),
        SettingsFieldLabel(text: t.typeToConfirm),
        SettingsTextField(controller: typed),
        const SizedBox(height: 18),
        Row(
          spacing: 10,
          children: [
            GhostButton(
              onPressed: () =>
                  Navigator.of(context).pop(RgExcludeResult.cancelled),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Text(t.cancel, style: AppText.captionStrong),
            ),
            Expanded(
              child: _ConfirmButton(
                key: E2eKeys.rgExcludeConfirm,
                label: isPermanent
                    ? t.confirmPermanent
                    : t.confirm(label: label),
                onPressed: isArmed
                    ? () => Navigator.of(context).pop(RgExcludeResult.confirmed)
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        // The way out, offered at the moment it is most useful rather than
        // buried on the card behind this dialog.
        GestureDetector(
          key: E2eKeys.rgExcludeTimeoutInstead,
          onTap: () =>
              Navigator.of(context).pop(RgExcludeResult.switchToTimeout),
          behavior: .opaque,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${t.altPrefix} '),
                TextSpan(
                  text: t.altLink,
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                ),
                TextSpan(text: ' ${t.altSuffix}'),
              ],
            ),
            textAlign: .center,
            style: AppText.caption.copyWith(color: Palette.inkFaint),
          ),
        ),
      ],
    );
  }
}

/// How the exclusion dialog was left.
enum RgExcludeResult { cancelled, confirmed, switchToTimeout }

class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        alignment: .center,
        decoration: BoxDecoration(
          color: isEnabled ? Palette.red : Palette.redFill16,
          borderRadius: AppRadii.brMd,
        ),
        child: Text(
          label,
          textAlign: .center,
          style: AppText.captionStrong.copyWith(
            color: isEnabled ? Palette.ink : Palette.inkFaint,
          ),
        ),
      ),
    );
  }
}

final _body = AppText.caption.copyWith(color: Palette.inkDim, height: 1.5);

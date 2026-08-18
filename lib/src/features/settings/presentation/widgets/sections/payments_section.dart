import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_fields.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';

/// The withdrawal methods on offer (UI stub until payments ship).
const List<String> _methods = [
  'USDT TRC-20',
  'USDT ERC-20',
  'Visa ···4821',
  'PayPal',
];

/// Settings → Payments: withdrawal method, auto-withdraw and the limits
/// pointer. UI stub — state is local until the payments backend exists.
class PaymentsSection extends HookWidget {
  const PaymentsSection({super.key, required this.onOpenResponsiblePlay});

  final VoidCallback onOpenResponsiblePlay;

  @override
  Widget build(BuildContext context) {
    final t = context.t.settings.payments;
    final method = useState(_methods.first);
    final isAutoWithdraw = useState(false);
    final thresholdController = useTextEditingController(text: '100');

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        SettingsCard(
          // No KYC exists yet — neither a domain nor an endpoint — so the card
          // carries no verification badge to imply one has been passed.
          title: t.title,
          children: [
            const SizedBox(height: 12),
            SettingsFieldLabel(text: t.method),
            SettingsSelect(
              options: _methods.map((m) => (m, m)).toList(),
              selected: method.value,
              onSelect: (v) => method.value = v,
            ),
            const SizedBox(height: 4),
            SettingsRow(
              label: t.autoWithdraw,
              description: t.autoWithdrawDesc(
                threshold: thresholdController.text,
              ),
              hasDivider: isAutoWithdraw.value,
              control: SettingsToggle(
                isOn: isAutoWithdraw.value,
                onChanged: (v) => isAutoWithdraw.value = v,
              ),
            ),
            if (isAutoWithdraw.value) ...[
              const SizedBox(height: 12),
              SettingsFieldLabel(text: t.threshold),
              SettingsTextField(
                controller: thresholdController,
                keyboardType: TextInputType.number,
              ),
            ],
          ],
        ),
        const SizedBox(height: 22),
        SettingsCard(
          title: t.limitsTitle,
          trailing: Text(
            t.limitsHint,
            style: AppText.caption.copyWith(color: Palette.inkFaint),
          ),
          children: [
            SettingsRow(
              label: t.limits,
              description: t.limitsDesc,
              hasDivider: false,
              control: GhostButton(
                onPressed: onOpenResponsiblePlay,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Text(
                  t.openResponsiblePlay,
                  style: AppText.captionStrong,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

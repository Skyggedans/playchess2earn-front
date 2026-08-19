import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/presentation/dialogs/close_account_dialog.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';

/// Settings → Close account: the red card with the balance reminder and the
/// destructive close action (wired to `DELETE /user/@me`).
class DangerSection extends StatelessWidget {
  const DangerSection({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.settings.danger;

    return SettingsCard(
      title: t.title,
      isDanger: true,
      children: [
        SettingsRow(
          label: t.withdrawFirst,
          description: t.withdrawFirstDesc,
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

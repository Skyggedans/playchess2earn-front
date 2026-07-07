import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';

/// Settings → Security: 2FA, password and active sessions. UI stub — the
/// backend has no 2FA or session registry yet.
class SecuritySection extends HookWidget {
  const SecuritySection({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.settings.security;
    final isTwoFaEnabled = useState(true);

    return SettingsCard(
      title: t.title,
      children: [
        SettingsRow(
          label: t.twoFa,
          description: t.twoFaDesc,
          control: SettingsToggle(
            isOn: isTwoFaEnabled.value,
            onChanged: (v) => isTwoFaEnabled.value = v,
          ),
        ),
        SettingsRow(
          label: t.password,
          description: t.passwordDesc,
          control: GhostButton(
            onPressed: () {},
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(t.changePassword, style: AppText.captionStrong),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(t.sessions, style: AppText.bodyStrong),
              const SizedBox(height: 12),
              _SessionTile(
                icon: Icons.laptop_mac_rounded,
                device: 'Chrome · Linux',
                meta: 'now',
                trailing: Text(
                  t.thisDevice,
                  style: AppText.captionStrong.copyWith(color: Palette.green),
                ),
              ),
              const SizedBox(height: 8),
              _SessionTile(
                icon: Icons.phone_iphone_rounded,
                device: 'Safari · iPhone',
                meta: '2 days ago',
                trailing: GestureDetector(
                  onTap: () {},
                  child: Text(
                    t.revoke,
                    style: AppText.captionStrong.copyWith(color: Palette.red),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.icon,
    required this.device,
    required this.meta,
    required this.trailing,
  });

  final IconData icon;
  final String device;
  final String meta;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: .center,
            decoration: BoxDecoration(
              color: Palette.navy3,
              borderRadius: AppRadii.brSm,
            ),
            child: Icon(icon, size: 18, color: Palette.inkDim),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(device, style: AppText.bodyStrong),
                const SizedBox(height: 2),
                Text(
                  meta,
                  style: AppText.caption.copyWith(color: Palette.inkDim),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          trailing,
        ],
      ),
    );
  }
}

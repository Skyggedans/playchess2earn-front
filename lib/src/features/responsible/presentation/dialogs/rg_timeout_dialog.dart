import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_dialog_shell.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_format.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_timeout_card.dart';

/// Confirms a timeout (mockup `RgTimeoutDialog`).
///
/// Pops `true` once the player has both read what it does and said so. The
/// acknowledgement is not ceremony: a timeout cannot be ended early, and that
/// is exactly the part people are surprised by afterwards.
class RgTimeoutDialog extends HookWidget {
  const RgTimeoutDialog({super.key, required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.timeout;
    final isAcknowledged = useState(false);
    final label = timeoutLabel(context, days);
    final endsAt = DateTime.now().add(Duration(days: days));

    return RgDialogShell(
      title: t.dialogTitle(label: label),
      subtitle: t.dialogSub,
      children: [
        RgBullet(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: t.point1Strong, style: AppText.captionStrong),
                TextSpan(text: t.point1(date: rgDate(endsAt, withTime: true))),
              ],
            ),
            style: _body,
          ),
        ),
        RgBullet(child: Text(t.point2, style: _body)),
        RgBullet(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${t.point3} '),
                TextSpan(text: t.point3Strong, style: AppText.captionStrong),
              ],
            ),
            style: _body,
          ),
        ),
        RgBullet(child: Text(t.point4, style: _body)),
        const SizedBox(height: 8),
        RgAcknowledgeCheck(
          label: t.acknowledge,
          isChecked: isAcknowledged.value,
          onChanged: (value) => isAcknowledged.value = value,
        ),
        const SizedBox(height: 18),
        Row(
          spacing: 10,
          children: [
            GhostButton(
              onPressed: () => Navigator.of(context).pop(false),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Text(t.cancel, style: AppText.captionStrong),
            ),
            Expanded(
              child: GoldButton(
                expand: true,
                onPressed: isAcknowledged.value
                    ? () => Navigator.of(context).pop(true)
                    : null,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                child: Text(
                  t.confirm(label: label),
                  style: AppText.captionStrong.copyWith(
                    color: Palette.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

final _body = AppText.caption.copyWith(color: Palette.inkDim, height: 1.5);

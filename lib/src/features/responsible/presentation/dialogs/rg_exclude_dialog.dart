import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_dialog_shell.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_format.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_exclusion_card.dart';
import 'package:playchess2earn/src/features/settings/integration/widgets.dart';

/// What a self-exclusion asks for before it happens (mockup `RgExcludeDialog`).
///
/// Two locks, not one: the checkbox and a typed word. A single tap away from
/// something that cannot be undone is not a decision, it is an accident — and
/// the way out is offered right there, as a 30-day timeout that ends on its own.
///
/// Pops [RgExcludeResult] so the caller can tell "confirmed" from "they took
/// the timeout instead".
class RgExcludeDialog extends HookWidget {
  const RgExcludeDialog({super.key, required this.months});

  /// Null = permanent.
  final int? months;

  @override
  Widget build(BuildContext context) {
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
  const _ConfirmButton({required this.label, required this.onPressed});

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

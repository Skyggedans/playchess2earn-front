import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Says what a recorded game records, before the browser is asked for any of
/// it (EG-730). Returns true when the player goes through with joining.
///
/// The browser's prompt used to be the first a player heard of it: the row
/// carries a small "Rec" chip, and the create form beside the lobby shows the
/// player's own Fair-play choice, which may well say Off. The press that
/// confirms here is the one the prompts follow, so the screen picker still
/// opens inside a click's user activation.
Future<bool> showRecordedJoinDialog(BuildContext context) async {
  final isConfirmed = await showDialog<bool>(
    context: context,
    barrierColor: Palette.overlayScrim,
    builder: (_) => const RecordedJoinDialog(),
  );

  return isConfirmed ?? false;
}

class RecordedJoinDialog extends StatelessWidget {
  const RecordedJoinDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.lobby.recordedJoin;

    return Dialog(
      backgroundColor: Palette.navy1,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.videocam_rounded,
                    size: 20,
                    color: Palette.yellow,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(t.title, style: AppText.h2)),
                ],
              ),
              const SizedBox(height: 12),
              Text(t.body, style: AppText.body),
              const SizedBox(height: 10),
              Text(t.note, style: AppText.captionFaint),
              const SizedBox(height: 10),
              Text(t.ownSetting, style: AppText.captionFaint),
              const SizedBox(height: 22),
              // Wrap rather than Row: at a phone's width the two labels are
              // wider than the dialog, and the confirming one must stay whole.
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: .end,
                children: [
                  GhostButton(
                    key: E2eKeys.lobbyRecordedJoinCancel,
                    onPressed: () => Navigator.of(context).pop(false),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Text(t.cancel),
                  ),
                  GoldButton(
                    key: E2eKeys.lobbyRecordedJoinConfirm,
                    onPressed: () => Navigator.of(context).pop(true),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Text(t.confirm),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

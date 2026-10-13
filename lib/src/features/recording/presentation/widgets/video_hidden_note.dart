import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/media_note_frame.dart';

/// `.mgh-vidnote` — the compact bar's line under its top row while this viewer
/// has hidden the feeds: says what Hide did not do, since a player who hid the
/// cameras may well think the opponent can no longer see them.
class VideoHiddenNote extends StatelessWidget {
  const VideoHiddenNote({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;

    return MediaNoteFrame(
      iconColor: Palette.inkFaint,
      title: l10n.hiddenTitle,
      detail: l10n.hiddenRecOn,
    );
  }
}

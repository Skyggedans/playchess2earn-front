import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/integration/capture_adapter.dart';

/// Share again, for a player of a Full game whose camera, microphone or screen
/// is not on the air: the game's room asks the browser again for each one, in
/// this click, and publishes what it hands back.
///
/// The room is asked before anything is awaited, because the screen picker
/// needs the click's user activation. Busy from the press until the room
/// answers, so a second press while the picker is still open asks nothing: one
/// picker, one publish. A source the browser still refuses is said in its own
/// words, and so is a press the room could not take yet — still joining or
/// reconnecting — which spent the click all the same. A press that finds the
/// room dropped joins it again and stays busy until the join settles: its
/// publish brings the camera and the microphone back, and the next press can
/// bring the screen. A restore that worked says nothing: the banner it sits in
/// goes once the server sees the sources.
class RestoreCaptureButton extends HookConsumerWidget {
  const RestoreCaptureButton({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBusy = useState(false);

    Future<void> restore() async {
      if (isBusy.value) return;

      isBusy.value = true;

      try {
        // No await before this call: the picker opens inside the click.
        final outcome = await ref
            .read(recordingRoomProvider(_gameId).notifier)
            .restoreCapture();

        if (!context.mounted) return;

        // Nothing else joins a room the SDK gave up on while the game's socket
        // stayed up: the tiles connect only when the game becomes joinable.
        final isDropped =
            outcome is CaptureRestoreNotAsked &&
            ref.read(recordingRoomProvider(_gameId)).isDisconnected;

        final l10n = context.t.recording.capture;

        final message = switch (outcome) {
          CaptureRestored() => null,
          CaptureRestoreRefused(:final refusal) => captureRefusalText(
            context,
            refusal,
          ),
          CaptureRestoreNotAsked() when isDropped => l10n.rejoining,
          CaptureRestoreNotAsked() => l10n.notReady,
        };

        if (message != null) AppSnack.of(context).error(message);

        if (isDropped) {
          await ref
              .read(recordingRoomProvider(_gameId).notifier)
              .connect(isSpectator: false);
        }
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return GoldButton(
      key: E2eKeys.gameRestoreCapture,
      onPressed: isBusy.value ? null : restore,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Text(
        context.t.recording.capture.shareAgain,
        style: AppText.captionStrong,
      ),
    );
  }
}

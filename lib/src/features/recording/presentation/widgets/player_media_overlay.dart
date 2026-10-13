import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/recording/application/peer_voice.dart';
import 'package:playchess2earn/src/features/recording/application/player_media.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/player_media.dart';

/// Opens `MediaOverlay` over the page: [nickname]'s camera, large, with what
/// their devices are doing — and, when [canMute] (a player looking at the
/// opponent), a way to silence them on this screen.
///
/// The mockup shows the player's shared screen here with the camera inset;
/// the product shares no screen, so the camera is the picture.
Future<void> showPlayerMediaOverlay(
  BuildContext context, {
  required String gameId,
  required String nickname,
  required bool canMute,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.t.recording.overlay.close,
    barrierColor: const Color(0xB806091A),
    pageBuilder: (context, _, _) => BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: _PlayerMediaOverlay(
              gameId: gameId,
              nickname: nickname,
              canMute: canMute,
            ),
          ),
        ),
      ),
    ),
  );
}

class _PlayerMediaOverlay extends HookConsumerWidget {
  const _PlayerMediaOverlay({
    required this._gameId,
    required this._nickname,
    required this._canMute,
  });

  final String _gameId;
  final String _nickname;
  final bool _canMute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ref.watch(recordingRoomProvider(_gameId)).room;

    useListenable(room);

    final participant = recordingParticipantFor(room, _nickname);
    final track = cameraTrackOf(participant);

    final isMuted = ref.watch(
      mutedPlayersProvider(
        _gameId,
      ).select((muted) => muted.contains(_nickname)),
    );

    return PlayerMediaOverlayView(
      nickname: _nickname,
      media: playerMediaOf(participant),
      video: track == null ? null : VideoTrackRenderer(track),
      isMuted: isMuted,
      onToggleMute: _canMute
          ? () => ref
                .read(mutedPlayersProvider(_gameId).notifier)
                .toggle(_nickname)
          : null,
      onClose: () => Navigator.of(context).pop(),
    );
  }
}

/// The overlay's card, drawn from plain inputs.
class PlayerMediaOverlayView extends StatelessWidget {
  const PlayerMediaOverlayView({
    super.key,
    required this.nickname,
    required this.media,
    required this.onClose,
    this.video,
    this.isMuted = false,
    this.onToggleMute,
  });

  final String nickname;

  /// What their devices are doing; null while they are not in the room.
  final PlayerMedia? media;

  final VoidCallback onClose;

  /// Their camera, once subscribed.
  final Widget? video;

  /// Whether this viewer muted them.
  final bool isMuted;

  /// Mute or unmute them here; without it there is no button.
  final VoidCallback? onToggleMute;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.overlay;
    final isCameraOn = media?.isCameraOn ?? false;
    final isMicOn = media?.isMicOn ?? false;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Material(
        color: Palette.navy2,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: .antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            spacing: 12,
            children: [
              Row(
                spacing: 8,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: Palette.yellow,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      l10n.title(nickname: nickname),
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: AppText.bodyStrong,
                    ),
                  ),
                  IconButton(
                    key: E2eKeys.gameMediaClose,
                    tooltip: l10n.close,
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: onClose,
                  ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ColoredBox(
                    color: Palette.navyVideoTile,
                    child: isCameraOn && video != null
                        ? video
                        : const Center(
                            child: Icon(
                              Icons.videocam_off_outlined,
                              size: 34,
                              color: Palette.inkFaint,
                            ),
                          ),
                  ),
                ),
              ),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                crossAxisAlignment: .center,
                children: [
                  _DeviceRow(
                    isOn: isCameraOn,
                    onIcon: Icons.videocam_outlined,
                    offIcon: Icons.videocam_off_outlined,
                    text: isCameraOn ? l10n.cameraOn : l10n.cameraOff,
                  ),
                  _DeviceRow(
                    isOn: isMicOn,
                    onIcon: Icons.mic_none_outlined,
                    offIcon: Icons.mic_off_outlined,
                    text: isMicOn ? l10n.micOn : l10n.micOff,
                  ),
                ],
              ),
              if (onToggleMute != null)
                OutlinedButton.icon(
                  key: E2eKeys.gameMuteOpponent,
                  onPressed: onToggleMute,
                  icon: Icon(isMuted ? Icons.volume_up : Icons.volume_off),
                  label: Text(
                    isMuted
                        ? l10n.unmute(nickname: nickname)
                        : l10n.mute(nickname: nickname),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
    required this.isOn,
    required this.onIcon,
    required this.offIcon,
    required this.text,
  });

  final bool isOn;
  final IconData onIcon;
  final IconData offIcon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = isOn ? Palette.green : Palette.red;

    return Row(
      mainAxisSize: .min,
      spacing: 6,
      children: [
        Icon(isOn ? onIcon : offIcon, size: 15, color: color),
        Text(text, style: AppText.caption.copyWith(color: color)),
      ],
    );
  }
}

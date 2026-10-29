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

/// Opens `MediaOverlay` over the page: [nickname]'s shared screen, large,
/// with their camera beside it and what their devices are doing — and, when
/// [canMute] (a player looking at the opponent), a way to silence them on
/// this screen.
///
/// A player with no screen shared (a phone, or a share not up yet) is shown
/// by their camera alone.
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
    final camera = cameraTrackOf(participant);
    final screen = screenTrackOf(participant);

    final isMuted = ref.watch(
      mutedPlayersProvider(
        _gameId,
      ).select((muted) => muted.contains(_nickname)),
    );

    return PlayerMediaOverlayView(
      nickname: _nickname,
      media: playerMediaOf(participant),
      screen: screen == null ? null : VideoTrackRenderer(screen, fit: .contain),
      // Beside a screen the camera is a small tile, filled edge to edge.
      video: camera == null
          ? null
          : VideoTrackRenderer(camera, fit: screen == null ? .contain : .cover),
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
    this.screen,
    this.video,
    this.isMuted = false,
    this.onToggleMute,
  });

  final String nickname;

  /// What their devices are doing; null while they are not in the room.
  final PlayerMedia? media;

  final VoidCallback onClose;

  /// Their shared screen, once subscribed: the large picture, with [video]
  /// in a tile beside it. Without one the camera is the picture.
  final Widget? screen;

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
    final isScreenOn = media?.isScreenOn ?? false;
    final camera = isCameraOn ? video : null;
    final screen = this.screen;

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
              // The picture is the one thing that gives up height in a window
              // too short for its ratio, never the controls under it.
              if (screen != null) ...[
                Flexible(
                  child: _Picture(aspectRatio: 16 / 10, child: screen),
                ),
                Row(
                  spacing: 12,
                  children: [
                    _CameraInset(label: l10n.cameraLabel, video: camera),
                    Expanded(
                      child: _DeviceRows(
                        isCameraOn: isCameraOn,
                        isScreenOn: isScreenOn,
                        isMicOn: isMicOn,
                        isStacked: true,
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Flexible(
                  child: _Picture(
                    aspectRatio: 4 / 3,
                    child: camera ?? const _CameraOff(size: 34),
                  ),
                ),
                _DeviceRows(
                  isCameraOn: isCameraOn,
                  isScreenOn: isScreenOn,
                  isMicOn: isMicOn,
                  isStacked: false,
                ),
              ],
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

/// The overlay's large area: the screen, or the camera without one. A box
/// shorter than its ratio keeps its width, and the feed fits inside it.
class _Picture extends StatelessWidget {
  const _Picture({required this._aspectRatio, required this._child});

  final double _aspectRatio;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: _aspectRatio,
        child: ColoredBox(color: Palette.navyVideoTile, child: _child),
      ),
    );
  }
}

/// The camera beside a shared screen: a small labelled tile, or the
/// camera-off glyph in it.
class _CameraInset extends StatelessWidget {
  const _CameraInset({required this._label, required this._video});

  final String _label;

  /// The camera while it is on; null draws it off.
  final Widget? _video;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 104,
        height: 74,
        child: ColoredBox(
          color: Palette.navyVideoTile,
          child: Stack(
            fit: .expand,
            children: [
              _video ?? const _CameraOff(size: 22),
              Positioned(
                left: 5,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: Palette.overlayBadge,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _label,
                    style: AppText.pill.copyWith(
                      fontSize: 10,
                      color: Palette.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraOff extends StatelessWidget {
  const _CameraOff({required this._size});

  final double _size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        Icons.videocam_off_outlined,
        size: _size,
        color: Palette.inkFaint,
      ),
    );
  }
}

/// What each device is doing: camera, the screen while it is shared, then
/// the microphone — stacked beside the camera tile, or in a line under the
/// camera alone.
class _DeviceRows extends StatelessWidget {
  const _DeviceRows({
    required this._isCameraOn,
    required this._isScreenOn,
    required this._isMicOn,
    required this._isStacked,
  });

  final bool _isCameraOn;
  final bool _isScreenOn;
  final bool _isMicOn;
  final bool _isStacked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.overlay;

    final rows = [
      _DeviceRow(
        isOn: _isCameraOn,
        onIcon: Icons.videocam_outlined,
        offIcon: Icons.videocam_off_outlined,
        text: _isCameraOn ? l10n.cameraOn : l10n.cameraOff,
      ),
      if (_isScreenOn)
        _DeviceRow(
          isOn: true,
          onIcon: Icons.desktop_windows_outlined,
          offIcon: Icons.desktop_windows_outlined,
          text: l10n.screenOn,
        ),
      _DeviceRow(
        isOn: _isMicOn,
        onIcon: Icons.mic_none_outlined,
        offIcon: Icons.mic_off_outlined,
        text: _isMicOn ? l10n.micOn : l10n.micOff,
      ),
    ];

    if (_isStacked) {
      return Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        spacing: 6,
        children: rows,
      );
    }

    return Wrap(
      spacing: 16,
      runSpacing: 6,
      crossAxisAlignment: .center,
      children: rows,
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

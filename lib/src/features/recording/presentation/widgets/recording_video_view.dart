import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/recording/application/player_media.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/application/spectator_access.dart';
import 'package:playchess2earn/src/features/recording/application/video_hidden.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/camera_tile.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/player_media_overlay.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/rec_mode_chip.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/show_hide_segment.dart';

/// The in-game video card, fed entirely by plain inputs so the recording
/// feature owns the LiveKit room without reaching into game state. The
/// consuming [VideoBlock] in the game feature maps the live game state onto
/// these props. Renders the loading, not-recordable and live states.
class RecordingVideoView extends StatelessWidget {
  const RecordingVideoView({
    super.key,
    required this.gameId,
    required this.recordable,
    required this.whiteNickname,
    required this.blackNickname,
    required this.ownNickname,
    required this.isSpectator,
    required this.connect,
    required this.isRecording,
  }) : _isLoading = false;

  /// The placeholder shown before the game state is available.
  const RecordingVideoView.loading({super.key})
    : gameId = '',
      recordable = true,
      whiteNickname = null,
      blackNickname = null,
      ownNickname = null,
      isSpectator = true,
      connect = false,
      isRecording = false,
      _isLoading = true;

  final String gameId;
  final bool recordable;
  final String? whiteNickname;
  final String? blackNickname;

  /// The viewer's own nickname, null for a spectator: their own tile opens
  /// without a Mute.
  final String? ownNickname;

  final bool isSpectator;

  /// Whether the client may join the LiveKit room.
  final bool connect;

  /// Whether egress is actually writing this game down. A separate question
  /// from [connect]: the room is joinable before the game starts, and nothing
  /// is being recorded then.
  final bool isRecording;

  final bool _isLoading;

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _LoadingVideoPanel();
    }

    if (!recordable) {
      return const _NoRecordingPanel();
    }

    return _LiveVideo(
      gameId: gameId,
      whiteNickname: whiteNickname,
      blackNickname: blackNickname,
      ownNickname: ownNickname,
      isSpectator: isSpectator,
      connect: connect,
      isRecording: isRecording,
    );
  }
}

class _LiveVideo extends HookConsumerWidget {
  const _LiveVideo({
    required this._gameId,
    required this._whiteNickname,
    required this._blackNickname,
    required this._ownNickname,
    required this._isSpectator,
    required this._connect,
    required this._isRecording,
  });

  final bool _connect;
  final bool _isRecording;
  final String _gameId;
  final String? _whiteNickname;
  final String? _blackNickname;
  final String? _ownNickname;
  final bool _isSpectator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.recording.videoPanel;
    final roomState = ref.watch(recordingRoomProvider(_gameId));
    final room = roomState.room;
    final isHidden = ref.watch(videoHiddenProvider(_gameId));

    // Rebuild on room events (participants joining, tracks publishing, ...).
    useListenable(room);

    // Drive the shared connection whenever the game allows it — not once: the
    // server deletes the LiveKit room when a round ends and creates a new one
    // for the rematch, and this panel stays mounted through both. connect() is
    // idempotent, so the info-bar tiles can call it too without coordinating.
    useEffect(() {
      if (!_connect) return null;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          unawaited(
            ref
                .read(recordingRoomProvider(_gameId).notifier)
                .connect(isSpectator: _isSpectator),
          );
        }
      });

      return null;
    }, [_connect]);

    final connectionError = switch (roomState.error) {
      null => null,
      .livekitNotConfigured => l10n.livekitNotConfigured,
      .cameraPermission => l10n.cameraPermission,
      .microphonePermission => l10n.microphonePermission,
      .bothPermissions => l10n.bothPermissions,
      .streamUnavailable => l10n.streamUnavailable,
    };

    // Whether spectators may see this player, for the switch under Hide. A
    // spectator has no such choice, and never loads one.
    final isVisibleToSpectators = _isSpectator
        ? null
        : ref.watch(spectatorAccessProvider(_gameId));

    final white = recordingParticipantFor(room, _whiteNickname);
    final black = recordingParticipantFor(room, _blackNickname);

    // A tile opens its player's share, as the compact tiles do; a seat still
    // waiting has nobody to show, and a private tile ignores it.
    VoidCallback? opensMediaOf(String? nickname) => nickname == null
        ? null
        : () => showPlayerMediaOverlay(
            context,
            gameId: _gameId,
            nickname: nickname,
            canMute: !_isSpectator && nickname != _ownNickname,
          );

    return _VideoPanelLayout(
      connectionError: connectionError,
      isConnecting: roomState.isConnecting,
      isRecording: _isRecording,
      isScreenCapable: ref.watch(isScreenCaptureSupportedProvider),
      onVisibilityChanged: (isVisible) => isVisible
          ? ref.read(videoHiddenProvider(_gameId).notifier).show()
          : ref.read(videoHiddenProvider(_gameId).notifier).hide(),
      showVideo: !isHidden,
      isVisibleToSpectators: isVisibleToSpectators,
      onSpectatorAccessChanged: (isVisible) => ref
          .read(spectatorAccessProvider(_gameId).notifier)
          .set(isVisible: isVisible),
      white: CameraTile(
        participant: white,
        nickname: _whiteNickname ?? '',
        isConnecting: roomState.isConnecting,
        waiting: _whiteNickname == null,
        isPrivate: playerMediaOf(white)?.isPrivate ?? false,
        onTap: opensMediaOf(_whiteNickname),
      ),
      black: CameraTile(
        participant: black,
        nickname: _blackNickname ?? '',
        isConnecting: roomState.isConnecting,
        waiting: _blackNickname == null,
        isPrivate: playerMediaOf(black)?.isPrivate ?? false,
        onTap: opensMediaOf(_blackNickname),
      ),
    );
  }
}

class _LoadingVideoPanel extends StatelessWidget {
  const _LoadingVideoPanel();

  @override
  Widget build(BuildContext context) => const _VideoPanelLayout(
    isConnecting: true,
    isRecording: false,
    // A placeholder, drawn as the desktop this wide panel mostly sits on
    // draws it once the game arrives.
    isScreenCapable: true,
    showVideo: true,
    white: CameraTile(nickname: '', isConnecting: true),
    black: CameraTile(nickname: '', isConnecting: true),
  );
}

/// The design's video card: a REC chip with a Show/Hide segment on top, and
/// for a player Spectators can see me under it, then either the two camera
/// tiles or the "video hidden" explainer.
class _VideoPanelLayout extends StatelessWidget {
  const _VideoPanelLayout({
    required this._white,
    required this._black,
    required this.isConnecting,
    required this.isRecording,
    required this._isScreenCapable,
    required this._showVideo,
    this._connectionError,
    this._onVisibilityChanged,
    this._isVisibleToSpectators,
    this._onSpectatorAccessChanged,
  });

  final Widget _black;
  final String? _connectionError;
  final bool isConnecting;
  final bool isRecording;

  /// Whether this device shares a screen in a Full game, so the chip draws
  /// that channel too.
  final bool _isScreenCapable;

  final ValueChanged<bool>? _onVisibilityChanged;

  /// Whether spectators may see this player; null for a spectator, who gets
  /// no switch.
  final bool? _isVisibleToSpectators;

  final ValueChanged<bool>? _onSpectatorAccessChanged;
  final bool _showVideo;
  final Widget _white;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 8,
              children: [
                RecModeChip(
                  isOn: true,
                  isScreenCapable: _isScreenCapable,
                  isLive: isRecording,
                ),
                ShowHideSegment(
                  showVideo: _showVideo,
                  onChanged: _onVisibilityChanged,
                ),
                if (_isVisibleToSpectators case final isVisible?)
                  _SpectatorAccessRow(
                    isVisible: isVisible,
                    onChanged: _onSpectatorAccessChanged,
                  ),
              ],
            ),
          ),
          if (_connectionError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
              child: Text(
                _connectionError,
                style: AppText.caption.copyWith(color: Palette.red),
              ),
            ),
          if (_showVideo)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(child: _white),
                  Expanded(child: _black),
                ],
              ),
            )
          else
            const _VideoHidden(),
        ],
      ),
    );
  }
}

/// A player's Spectators can see me, under Hide: their camera, microphone and
/// screen together, for this game. The line under it says who sees them as
/// it stands; the opponent and the recording always do.
class _SpectatorAccessRow extends StatelessWidget {
  const _SpectatorAccessRow({required this._isVisible, this._onChanged});

  final bool _isVisible;
  final ValueChanged<bool>? _onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;

    return Row(
      spacing: 8,
      children: [
        Icon(
          _isVisible ? Icons.groups_outlined : Icons.group_off_outlined,
          size: 16,
          color: _isVisible ? Palette.yellow : Palette.inkDim,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            spacing: 2,
            children: [
              Text(l10n.spectatorsCanSee, style: AppText.captionStrong),
              Text(
                _isVisible ? l10n.spectatorsOnHint : l10n.spectatorsOffHint,
                style: AppText.statusLabel.copyWith(color: Palette.inkDim),
              ),
            ],
          ),
        ),
        MiniSwitch(
          key: E2eKeys.gameSpectatorAccess,
          value: _isVisible,
          onChanged: _onChanged,
        ),
      ],
    );
  }
}

/// Shown in place of the camera tiles when the game isn't recordable: a short
/// note that nothing is being captured. No REC chip — the channels aren't
/// active, so the always-green chip would be misleading here.
class _NoRecordingPanel extends StatelessWidget {
  const _NoRecordingPanel();

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;

    return Container(
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: .start,
              spacing: 11,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Palette.navy1,
                    border: Border.all(color: Palette.line),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.videocam_off_outlined,
                    size: 18,
                    color: Palette.inkDim,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    spacing: 3,
                    children: [
                      Text(l10n.offTitle, style: AppText.captionStrong),
                      Text(
                        l10n.offDesc,
                        style: AppText.statusLabel.copyWith(
                          color: Palette.inkDim,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// `video-hidden` — shown instead of the tiles when the viewer mutes them.
class _VideoHidden extends StatelessWidget {
  const _VideoHidden();

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: .start,
        spacing: 11,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.navy1,
              border: Border.all(color: Palette.line),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.visibility_off_outlined,
              size: 18,
              color: Palette.inkDim,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: 3,
              children: [
                Text(l10n.hiddenTitle, style: AppText.captionStrong),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${l10n.hiddenDesc}\n'),
                      TextSpan(
                        text: l10n.hiddenRecOn,
                        style: const TextStyle(color: Palette.ink),
                      ),
                    ],
                  ),
                  style: AppText.statusLabel.copyWith(
                    color: Palette.inkDim,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

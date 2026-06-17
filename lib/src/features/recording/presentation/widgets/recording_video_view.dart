import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:livekit_client/livekit_client.dart'
    as livekit
    show ConnectionState;
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/camera_tile.dart';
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
    required this.isSpectator,
    required this.connect,
  }) : _isLoading = false;

  /// The placeholder shown before the game state is available.
  const RecordingVideoView.loading({super.key})
    : gameId = '',
      recordable = true,
      whiteNickname = null,
      blackNickname = null,
      isSpectator = true,
      connect = false,
      _isLoading = true;

  final String gameId;
  final bool recordable;
  final String? whiteNickname;
  final String? blackNickname;
  final bool isSpectator;
  final bool connect;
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
      isSpectator: isSpectator,
      connect: connect,
    );
  }
}

class _LiveVideo extends HookConsumerWidget {
  const _LiveVideo({
    required this._gameId,
    required this._whiteNickname,
    required this._blackNickname,
    required this._isSpectator,
    required this._connect,
  });

  final bool _connect;
  final String _gameId;
  final String? _whiteNickname;
  final String? _blackNickname;
  final bool _isSpectator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.recording.videoPanel;
    final room = useMemoized(Room.new);
    final connectScheduled = useRef(false);
    final isConnecting = useState(false);
    final showVideo = useState(true);
    final connectionError = useState<String?>(null);
    final getRoomToken = ref.watch(getRecordingRoomTokenUseCaseProvider);

    // Rebuild on room events (participants joining, tracks publishing, ...).
    useListenable(room);

    useEffect(() {
      return () => unawaited(_disposeRoom(room));
    }, [room]);

    Future<void> publishPlayerMedia() async {
      final localParticipant = room.localParticipant;

      if (localParticipant == null) {
        return;
      }

      var cameraDenied = false;
      var microphoneDenied = false;

      try {
        await localParticipant.setCameraEnabled(true);
      } catch (_) {
        cameraDenied = true;
      }

      try {
        await localParticipant.setMicrophoneEnabled(true);
      } catch (_) {
        microphoneDenied = true;
      }

      if (!(cameraDenied || microphoneDenied) || !context.mounted) {
        return;
      }

      connectionError.value = cameraDenied && microphoneDenied
          ? l10n.bothPermissions
          : cameraDenied
          ? l10n.cameraPermission
          : l10n.microphonePermission;
    }

    Future<void> doConnect() async {
      if (isConnecting.value ||
          room.connectionState != livekit.ConnectionState.disconnected) {
        return;
      }

      if (AppConfig.livekiturl.isEmpty) {
        connectionError.value = l10n.livekitNotConfigured;

        return;
      }

      isConnecting.value = true;
      connectionError.value = null;

      try {
        final token = await getRoomToken(_gameId);

        await room.connect(AppConfig.livekiturl, token);

        if (!_isSpectator) {
          await publishPlayerMedia();
        }
      } catch (_) {
        if (context.mounted) {
          connectionError.value = l10n.streamUnavailable;
        }
      } finally {
        if (context.mounted) {
          isConnecting.value = false;
        }
      }
    }

    if (_connect && !connectScheduled.value) {
      connectScheduled.value = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          unawaited(doConnect());
        }
      });
    }

    return _VideoPanelLayout(
      connectionError: connectionError.value,
      isConnecting: isConnecting.value,
      onVisibilityChanged: (visible) => showVideo.value = visible,
      showVideo: showVideo.value,
      white: CameraTile(
        participant: _participantFor(room, _whiteNickname),
        nickname: _whiteNickname ?? '',
        isConnecting: isConnecting.value,
      ),
      black: CameraTile(
        participant: _participantFor(room, _blackNickname),
        nickname: _blackNickname ?? '',
        isConnecting: isConnecting.value,
      ),
    );
  }
}

Future<void> _disposeRoom(Room room) async {
  try {
    await room.disconnect();
  } catch (_) {
    // The server can remove the room before a rematch panel is disposed.
    // Disconnect is cleanup only, so a timeout must not escape unhandled.
  }

  try {
    await room.dispose();
  } catch (_) {
    // Disposing a partially disconnected room is best-effort cleanup.
  }
}

Participant? _participantFor(Room room, String? nickname) {
  if (nickname == null) {
    return null;
  }

  final localParticipant = room.localParticipant;
  final participants = <Participant>[
    ?localParticipant,
    ...room.remoteParticipants.values,
  ];

  return participants.firstWhereOrNull(
    (participant) => _participantNickname(participant) == nickname,
  );
}

String? _participantNickname(Participant participant) {
  final nickname = _participantMetadata(participant)['nickname'];

  if (nickname is String && nickname.isNotEmpty) {
    return nickname;
  }

  if (participant.name.isNotEmpty && participant.name != 'Spectator') {
    return participant.name;
  }

  // Backward compatibility for tokens minted before participant metadata was
  // introduced.
  return participant.identity;
}

Map<String, Object?> _participantMetadata(Participant participant) {
  final metadata = participant.metadata;

  if (metadata == null || metadata.isEmpty) {
    return const {};
  }

  try {
    final decoded = jsonDecode(metadata);

    if (decoded is Map<String, Object?>) {
      return decoded;
    }

    if (decoded is Map) {
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    }
  } catch (_) {
    return const {};
  }

  return const {};
}

class _LoadingVideoPanel extends StatelessWidget {
  const _LoadingVideoPanel();

  @override
  Widget build(BuildContext context) => const _VideoPanelLayout(
    isConnecting: true,
    showVideo: true,
    white: CameraTile(nickname: '', isConnecting: true),
    black: CameraTile(nickname: '', isConnecting: true),
  );
}

/// The design's video card: a REC chip with a Show/Hide segment on top, then
/// either the two camera tiles or the "video hidden" explainer.
class _VideoPanelLayout extends StatelessWidget {
  const _VideoPanelLayout({
    required this._white,
    required this._black,
    required this.isConnecting,
    required this._showVideo,
    this._connectionError,
    this._onVisibilityChanged,
  });

  final Widget _black;
  final String? _connectionError;
  final bool isConnecting;
  final ValueChanged<bool>? _onVisibilityChanged;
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
                const RecModeChip(),
                ShowHideSegment(
                  showVideo: _showVideo,
                  onChanged: _onVisibilityChanged,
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

/// Shown in place of the camera tiles when the game isn't recordable: the
/// "off" recording chip and a short note that nothing is being captured.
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
          const Padding(
            padding: EdgeInsets.fromLTRB(10, 10, 10, 0),
            child: RecModeChip(on: false),
          ),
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

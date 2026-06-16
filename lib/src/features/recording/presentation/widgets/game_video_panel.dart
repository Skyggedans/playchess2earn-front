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
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';

class GameVideoPanel extends ConsumerWidget {
  const GameVideoPanel({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(_gameId));

    return gameStateAsync.maybeWhen(
      data: (gameState) {
        if (gameState.lobbyGame?.recordable != true) {
          return const _NoRecordingPanel();
        }

        return _LiveGameVideoPanel(
          key: ValueKey('$_gameId-${gameState.currentRoundNumber}'),
          gameId: _gameId,
          state: gameState,
          connect: _canJoinRecordingRoom(gameState.status),
        );
      },
      orElse: () => const _LoadingVideoPanel(),
    );
  }

  bool _canJoinRecordingRoom(GameStatus? status) {
    return !const <GameStatus?>[
      null,
      GameStatus.aborted,
      GameStatus.drawn,
      GameStatus.finished,
      GameStatus.givenUp,
      GameStatus.resigned,
      GameStatus.timedOut,
      GameStatus.waitingForOpponent,
    ].contains(status);
  }
}

class _LiveGameVideoPanel extends HookConsumerWidget {
  const _LiveGameVideoPanel({
    super.key,
    required this._gameId,
    required this._state,
    required this._connect,
  });

  final bool _connect;
  final String _gameId;
  final GameState _state;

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

        if (!_state.isSpectator) {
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
      white: _CameraTile(
        participant: _participantFor(room, _state.whitePlayerNickname),
        nickname: _state.whitePlayerNickname ?? '',
        isConnecting: isConnecting.value,
      ),
      black: _CameraTile(
        participant: _participantFor(room, _state.blackPlayerNickname),
        nickname: _state.blackPlayerNickname ?? '',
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
    white: _CameraTile(nickname: '', isConnecting: true),
    black: _CameraTile(nickname: '', isConnecting: true),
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
                const _RecModeChip(),
                _ShowHideSegment(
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

/// `recmode` — the recording status chip: REC lead, captured channels, state.
///
/// When [on] is false the chip switches to its muted "off" variant — a plain
/// outline, no pulsing dot, and struck-through channel icons.
class _RecModeChip extends StatelessWidget {
  const _RecModeChip({this._on = true});

  final bool _on;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;
    final channelColor = _on ? Palette.green : Palette.inkFaint;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _on ? Palette.green.withValues(alpha: 0.07) : Colors.transparent,
        border: Border.all(
          color: _on ? Palette.green.withValues(alpha: 0.32) : Palette.line,
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        spacing: 8,
        children: [
          if (_on)
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: Palette.red,
                shape: .circle,
              ),
            ),
          Text(
            l10n.rec,
            style: AppText.label.copyWith(
              fontSize: 10,
              letterSpacing: 1.2,
              color: _on ? Palette.red : Palette.inkFaint,
            ),
          ),
          const Spacer(),
          Icon(
            _on
                ? Icons.desktop_windows_outlined
                : Icons.desktop_access_disabled_outlined,
            size: 14,
            color: channelColor,
          ),
          Icon(
            _on ? Icons.mic_none_outlined : Icons.mic_off_outlined,
            size: 14,
            color: channelColor,
          ),
          Icon(
            _on ? Icons.videocam_outlined : Icons.videocam_off_outlined,
            size: 14,
            color: channelColor,
          ),
          const Spacer(),
          Text(
            _on ? l10n.on : l10n.off,
            style: AppText.label.copyWith(
              fontSize: 10.5,
              letterSpacing: 0,
              color: channelColor,
            ),
          ),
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
            child: _RecModeChip(on: false),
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

/// `seg` — the gold Show/Hide segmented switch.
class _ShowHideSegment extends StatelessWidget {
  const _ShowHideSegment({required this._showVideo, this._onChanged});

  final ValueChanged<bool>? _onChanged;
  final bool _showVideo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Palette.navy1,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              icon: Icons.visibility_outlined,
              label: l10n.show,
              selected: _showVideo,
              onTap: _onChanged == null ? null : () => _onChanged(true),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              icon: Icons.visibility_off_outlined,
              label: l10n.hide,
              selected: !_showVideo,
              onTap: _onChanged == null ? null : () => _onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this._icon,
    required this._label,
    required this._selected,
    this._onTap,
  });

  final IconData _icon;
  final String _label;
  final VoidCallback? _onTap;
  final bool _selected;

  @override
  Widget build(BuildContext context) {
    final foreground = _selected ? Palette.onPrimary : Palette.inkDim;

    return Material(
      color: _selected ? Palette.yellow : Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: _onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: .center,
            spacing: 6,
            children: [
              Icon(_icon, size: 14, color: foreground),
              Text(
                _label,
                style: AppText.status.copyWith(
                  fontWeight: FontWeight.w800,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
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

/// `vid` — one camera feed: video with a name badge and a mic indicator, or
/// the "hid video & sound" / waiting fallbacks.
class _CameraTile extends StatelessWidget {
  const _CameraTile({
    required this._nickname,
    required this._isConnecting,
    this._participant,
  });

  final bool _isConnecting;
  final String _nickname;
  final Participant? _participant;

  VideoTrack? get _track =>
      _participant?.videoTrackPublications
              .where((publication) => publication.source == TrackSource.camera)
              .firstOrNull
              ?.track
          as VideoTrack?;

  bool get _micMuted =>
      _participant?.audioTrackPublications.none(
        (publication) => !publication.muted,
      ) ??
      true;

  @override
  Widget build(BuildContext context) {
    final track = _track;
    final hasVideo = track != null && !track.muted;

    return AspectRatio(
      aspectRatio: 16 / 11,
      child: Container(
        clipBehavior: .antiAlias,
        decoration: BoxDecoration(
          color: Palette.navyVideoTile,
          border: Border.all(color: Palette.lineStrong),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _SilhouetteBackdrop(nickname: _nickname),
            if (hasVideo)
              VideoTrackRenderer(track)
            else if (!_isConnecting && _participant != null)
              _HiddenOverlay(nickname: _nickname),
            if (!hasVideo && (_isConnecting || _participant == null))
              const Positioned(
                right: 7,
                bottom: 7,
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Palette.inkDim,
                  ),
                ),
              ),
            if (_nickname.isNotEmpty)
              Positioned(
                left: 7,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Palette.overlayBadge,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _nickname,
                    style: AppText.pill.copyWith(
                      fontSize: 10.5,
                      color: Palette.ink,
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 7,
              bottom: 7,
              child: Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Palette.overlayBadge,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(
                  _micMuted ? Icons.mic_off_outlined : Icons.mic_none_outlined,
                  size: 14,
                  color: Palette.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The tile's resting state: a radial gradient tinted per player with a
/// person silhouette — the video feed renders on top of it once available.
class _SilhouetteBackdrop extends StatelessWidget {
  const _SilhouetteBackdrop({required this._nickname});

  final String _nickname;

  double get _hue {
    if (_nickname.isEmpty) {
      return 222;
    }

    var hash = 0;

    for (final unit in _nickname.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }

    return (hash % 360).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final hue = _hue;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.64),
          radius: 1.1,
          colors: [
            HSLColor.fromAHSL(1, hue, 0.35, 0.40).toColor(),
            HSLColor.fromAHSL(1, hue, 0.30, 0.14).toColor(),
          ],
          stops: const [0, 0.7],
        ),
      ),
      child: CustomPaint(painter: _SilhouettePainter()),
    );
  }
}

class _SilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Palette.ink.withValues(alpha: 0.16);
    final unit = size.height / 70;
    final centerX = size.width / 2;

    // Head.
    canvas.drawCircle(Offset(centerX, 34 * unit), 13 * unit, paint);

    // Shoulders: a half-disc rising from the bottom edge.
    canvas.drawArc(
      Rect.fromCircle(center: Offset(centerX, 70 * unit), radius: 22 * unit),
      3.14159,
      3.14159,
      true,
      paint,
    );
  }

  @override
  bool shouldRepaint(_SilhouettePainter oldDelegate) => false;
}

/// `vid-off` — the participant disabled their camera.
class _HiddenOverlay extends StatelessWidget {
  const _HiddenOverlay({required this._nickname});

  final String _nickname;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;

    return ColoredBox(
      color: Palette.overlayScrim,
      child: Column(
        mainAxisAlignment: .center,
        spacing: 4,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.yellowFill08,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.visibility_off_outlined,
              size: 15,
              color: Palette.inkDim,
            ),
          ),
          Text(
            l10n.hidVideo(nickname: _nickname),
            textAlign: .center,
            style: AppText.label.copyWith(fontSize: 10, letterSpacing: 0),
          ),
          Text(
            l10n.cantSeeYou,
            textAlign: .center,
            style: AppText.statusLabel.copyWith(
              fontSize: 9,
              color: Palette.inkFaint,
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:livekit_client/livekit_client.dart'
    as livekit
    show ConnectionState;
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';

class GameVideoPanel extends ConsumerWidget {
  const GameVideoPanel({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));

    return gameStateAsync.maybeWhen(
      data: (gameState) {
        if (gameState.lobbyGame?.recordable != true) {
          return const SizedBox.shrink();
        }

        return _LiveGameVideoPanel(
          key: ValueKey('$gameId-${gameState.currentRoundNumber}'),
          gameId: gameId,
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

class _LiveGameVideoPanel extends ConsumerStatefulWidget {
  const _LiveGameVideoPanel({
    super.key,
    required this.gameId,
    required this.state,
    required this.connect,
  });

  final bool connect;
  final String gameId;
  final GameState state;

  @override
  ConsumerState<_LiveGameVideoPanel> createState() =>
      _LiveGameVideoPanelState();
}

class _LiveGameVideoPanelState extends ConsumerState<_LiveGameVideoPanel> {
  late final Room _room;
  bool _connectScheduled = false;
  bool _isConnecting = false;
  bool _showVideo = true;
  String? _connectionError;

  @override
  void initState() {
    super.initState();

    _room = Room();
    _room.addListener(_onRoomChanged);
  }

  @override
  void dispose() {
    _room.removeListener(_onRoomChanged);
    unawaited(_disposeRoom());

    super.dispose();
  }

  Future<void> _disposeRoom() async {
    try {
      await _room.disconnect();
    } catch (_) {
      // The server can remove the room before a rematch panel is disposed.
      // Disconnect is cleanup only, so a timeout must not escape unhandled.
    }

    try {
      await _room.dispose();
    } catch (_) {
      // Disposing a partially disconnected room is best-effort cleanup.
    }
  }

  void _onRoomChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _scheduleConnect(Future<String> Function(String gameId) getRoomToken) {
    if (!widget.connect || _connectScheduled) {
      return;
    }

    _connectScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_connect(getRoomToken));
      }
    });
  }

  Future<void> _connect(
    Future<String> Function(String gameId) getRoomToken,
  ) async {
    if (_isConnecting ||
        _room.connectionState != livekit.ConnectionState.disconnected) {
      return;
    }

    if (AppConfig.livekiturl.isEmpty) {
      setState(() {
        _connectionError = 'LiveKit URL is not configured';
      });

      return;
    }

    setState(() {
      _isConnecting = true;
      _connectionError = null;
    });

    try {
      final token = await getRoomToken(widget.gameId);

      await _room.connect(AppConfig.livekiturl, token);

      if (!widget.state.isSpectator) {
        await _publishPlayerMedia();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _connectionError = 'Recording stream is unavailable';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isConnecting = false;
        });
      }
    }
  }

  Future<void> _publishPlayerMedia() async {
    final localParticipant = _room.localParticipant;

    if (localParticipant == null) {
      return;
    }

    final deniedDevices = <String>[];

    try {
      await localParticipant.setCameraEnabled(true);
    } catch (_) {
      deniedDevices.add('camera');
    }

    try {
      await localParticipant.setMicrophoneEnabled(true);
    } catch (_) {
      deniedDevices.add('microphone');
    }

    if (deniedDevices.isEmpty || !mounted) {
      return;
    }

    setState(() {
      _connectionError = switch (deniedDevices.length) {
        1 =>
          '${_capitalize(deniedDevices.first)} permission is required for recording',
        _ => 'Camera and microphone permissions are required for recording',
      };
    });
  }

  String _capitalize(String value) =>
      value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

  Participant? _participantFor(String? nickname) {
    if (nickname == null) {
      return null;
    }

    final localParticipant = _room.localParticipant;
    final participants = <Participant>[
      ?localParticipant,
      ..._room.remoteParticipants.values,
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

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final getRoomToken = ref.watch(getRecordingRoomTokenUseCaseProvider);

    _scheduleConnect(getRoomToken.call);

    return _VideoPanelLayout(
      connectionError: _connectionError,
      isConnecting: _isConnecting,
      onVisibilityChanged: (visible) => setState(() => _showVideo = visible),
      showVideo: _showVideo,
      white: _PlayerCameraTile(
        participant: _participantFor(state.whitePlayerNickname),
        nickname: state.whitePlayerNickname ?? '',
        showVideo: _showVideo,
      ),
      black: _PlayerCameraTile(
        participant: _participantFor(state.blackPlayerNickname),
        nickname: state.blackPlayerNickname ?? '',
        showVideo: _showVideo,
      ),
    );
  }
}

class _LoadingVideoPanel extends StatelessWidget {
  const _LoadingVideoPanel();

  @override
  Widget build(BuildContext context) => const _VideoPanelLayout(
    isConnecting: true,
    showVideo: true,
    white: _PlayerCameraTile(nickname: '', showVideo: true),
    black: _PlayerCameraTile(nickname: '', showVideo: true),
  );
}

class _VideoPanelLayout extends StatelessWidget {
  const _VideoPanelLayout({
    required this.white,
    required this.black,
    required this.isConnecting,
    required this.showVideo,
    this.connectionError,
    this.onVisibilityChanged,
  });

  final Widget black;
  final String? connectionError;
  final bool isConnecting;
  final ValueChanged<bool>? onVisibilityChanged;
  final bool showVideo;
  final Widget white;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: context.appColors.backgroundSwatch.shade600,
      child: SizedBox(
        height: 194,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: white),
                    const SizedBox(width: 11),
                    Expanded(child: black),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      connectionError ??
                          (isConnecting
                              ? 'Connecting to player media...'
                              : 'The game video and audio will be available for viewing.'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.bodySmallTextStyle!.copyWith(
                        color: Colors.grey,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _VisibilitySelector(
                    enabled: onVisibilityChanged != null,
                    showVideo: showVideo,
                    onChanged: onVisibilityChanged,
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

class _VisibilitySelector extends StatelessWidget {
  const _VisibilitySelector({
    required this.enabled,
    required this.showVideo,
    this.onChanged,
  });

  final bool enabled;
  final ValueChanged<bool>? onChanged;
  final bool showVideo;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: context.appColors.backgroundSwatch.shade800,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Row(
      mainAxisSize: .min,
      children: [
        _VisibilityButton(
          icon: Icons.visibility_outlined,
          label: 'Show',
          selected: showVideo,
          onTap: enabled ? () => onChanged?.call(true) : null,
        ),
        const SizedBox(width: 4),
        _VisibilityButton(
          icon: Icons.visibility_off_outlined,
          label: 'Hide',
          selected: !showVideo,
          onTap: enabled ? () => onChanged?.call(false) : null,
        ),
      ],
    ),
  );
}

class _VisibilityButton extends StatelessWidget {
  const _VisibilityButton({
    required this.icon,
    required this.label,
    required this.selected,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Material(
    color: selected
        ? context.appColors.primarySwatch.shade700
        : Colors.transparent,
    borderRadius: BorderRadius.circular(4),
    child: InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected
                  ? context.appColors.backgroundSwatch
                  : Colors.grey,
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: context.bodySmallTextStyle!.copyWith(
                color: selected
                    ? context.appColors.backgroundSwatch
                    : Colors.grey,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PlayerCameraTile extends StatelessWidget {
  const _PlayerCameraTile({
    required this.nickname,
    required this.showVideo,
    this.participant,
  });

  final String nickname;
  final Participant? participant;
  final bool showVideo;

  VideoTrack? get _track =>
      participant?.videoTrackPublications
              .where((publication) => publication.source == TrackSource.camera)
              .firstOrNull
              ?.track
          as VideoTrack?;

  @override
  Widget build(BuildContext context) {
    final track = _track;

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: ColoredBox(
        color: context.appColors.backgroundSwatch.shade800,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (showVideo && track != null && !track.muted)
              VideoTrackRenderer(track)
            else
              Icon(
                showVideo
                    ? Icons.videocam_off_outlined
                    : Icons.visibility_off_outlined,
                color: Colors.grey,
                size: 26,
              ),
            if (nickname.isNotEmpty)
              Positioned(
                top: 10,
                left: 12,
                child: Text(
                  nickname,
                  style: context.labelSmallTextStyle!.copyWith(
                    color: Colors.white,
                    shadows: const [Shadow(blurRadius: 3)],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

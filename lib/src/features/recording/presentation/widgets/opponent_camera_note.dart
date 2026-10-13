import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/recording/application/player_media.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/player_media.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/media_note_frame.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/mini_tile_state.dart';

/// What the opponent's media stopped doing, worth a line under the bar.
enum OpponentMediaNote { hidCameraAndMic, cameraOff }

/// The note for an opponent tile in [state], if any: only a camera that is off
/// while they are in the room is news.
OpponentMediaNote? opponentMediaNoteOf({
  required MiniTileState state,
  PlayerMedia? media,
}) {
  if (state != .cameraOff) return null;

  return (media?.isMicOn ?? false) ? .cameraOff : .hidCameraAndMic;
}

/// `.mgh-vidnote` for the opponent: reads the shared room and says so when
/// [nickname] is in it with their camera off.
class OpponentCameraNote extends HookConsumerWidget {
  const OpponentCameraNote({
    super.key,
    required this.gameId,
    required this.nickname,
  });

  final String gameId;
  final String nickname;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomState = ref.watch(recordingRoomProvider(gameId));

    useListenable(roomState.room);

    final media = playerMediaOf(
      recordingParticipantFor(roomState.room, nickname),
    );

    final note = opponentMediaNoteOf(
      state: miniTileStateOf(
        isHidden: false,
        isConnecting: roomState.isConnecting,
        hasError: roomState.error != null,
        media: media,
      ),
      media: media,
    );

    if (note == null) return const SizedBox.shrink();

    return OpponentCameraNoteView(nickname: nickname, note: note);
  }
}

class OpponentCameraNoteView extends StatelessWidget {
  const OpponentCameraNoteView({
    super.key,
    required this.nickname,
    required this.note,
  });

  final String nickname;
  final OpponentMediaNote note;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;

    final (title, detail) = switch (note) {
      .hidCameraAndMic => (
        l10n.opponentHidCameraAndMic(nickname: nickname),
        l10n.cantSeeOrHearThem,
      ),
      .cameraOff => (
        l10n.opponentCameraOff(nickname: nickname),
        l10n.cantSeeThem,
      ),
    };

    return MediaNoteFrame(iconColor: Palette.red, title: title, detail: detail);
  }
}

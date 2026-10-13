import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/recording/application/peer_voice.dart';

/// `.mgh-voice` — a player's line about sound between them and the opponent:
/// amber when this player muted them (a tap unmutes), red when the opponent
/// muted this player. Nothing while both can hear each other.
///
/// Watching it is also what keeps the line to the opponent open, so only a
/// player's bar mounts it — a spectator has no opponent to tell.
class VoiceNote extends ConsumerWidget {
  const VoiceNote({
    super.key,
    required this.gameId,
    required this.peerNickname,
  });

  final String gameId;
  final String peerNickname;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.recording.voice;

    final isPeerMuted = ref.watch(
      mutedPlayersProvider(
        gameId,
      ).select((muted) => muted.contains(peerNickname)),
    );

    final isMutedByPeer = ref.watch(mutedByPeerProvider(gameId, peerNickname));

    final Widget pill;

    if (isPeerMuted) {
      pill = _Pill(
        key: E2eKeys.gameUnmuteOpponent,
        color: Palette.yellow,
        text: l10n.youMuted(nickname: peerNickname),
        hint: l10n.youMutedHint,
        onTap: () => ref
            .read(mutedPlayersProvider(gameId).notifier)
            .toggle(peerNickname),
      );
    } else if (isMutedByPeer) {
      pill = _Pill(
        color: Palette.red,
        text: l10n.mutedYou(nickname: peerNickname),
        hint: l10n.mutedYouHint,
      );
    } else {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: pill,
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.color,
    required this.text,
    required this.hint,
    this.onTap,
  });

  final Color color;
  final String text;
  final String hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: hint,
      child: Material(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            child: Row(
              mainAxisSize: .min,
              spacing: 5,
              children: [
                Icon(Icons.mic_off, size: 13, color: color),
                Flexible(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: AppText.label.copyWith(
                      fontSize: 10.5,
                      letterSpacing: 0,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

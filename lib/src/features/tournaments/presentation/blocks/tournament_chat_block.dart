import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/chat/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_chat_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/chat_channel_tabs.dart';

/// `t3chat` — the arena chat, which the design keeps on screen rather than in
/// the page's scroll: it is the part of a tournament that is worth watching
/// between your own games.
///
/// Guests read but cannot post — that is the backend's rule, not a UI choice —
/// so the composer is replaced by an invitation to sign in rather than left as
/// a field whose messages would vanish into an unopened socket.
class TournamentChatBlock extends ConsumerWidget {
  const TournamentChatBlock({
    super.key,
    required this._tournamentId,
    required this._isLive,
  });

  final String _tournamentId;

  /// Board channels only mean something while pairings exist.
  final bool _isLive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.tournaments.chat;
    final viewer = ref.watch(currentUserProvider).value;
    final room = ref.watch(tournamentChatRoomProvider(_tournamentId));
    final selected = ref.watch(tournamentChatChannelProvider(_tournamentId));

    final boards = _isLive
        ? (ref.watch(tournamentBoardsProvider(_tournamentId)).value ?? [])
              .where((board) => !board.isFinished)
              .map(
                (board) =>
                    (number: board.boardNumber, watchers: board.watchers),
              )
              .take(tournamentChatBoardChannels)
              .toList()
        : const <({int number, int watchers})>[];

    // The live frame carries the count on every tick; the snapshot answers for
    // the moment before the socket has said anything, and for an arena that is
    // not running and so is not broadcasting at all.
    final reported =
        ref
            .watch(tournamentLiveControllerProvider(_tournamentId))
            .value
            ?.chatOnline ??
        ref.watch(tournamentProvider(_tournamentId)).value?.chatOnline ??
        0;

    // Never fewer than one, because you are reading it. The server counts the
    // room when the page is read, which is before this browser's subscription
    // has reached it — a running arena corrects that on its next frame, and one
    // that is over never sends another. Showing an empty room to the person
    // sitting in it is the one answer that cannot be true.
    final online = math.max(reported, 1);

    final mute = viewer?.mute;

    final disabledHint = switch (viewer) {
      null => context.t.chat.disabled.signIn,
      _ when mute != null =>
        mute.until == null
            ? context.t.chat.disabled.mutedPermanently
            : context.t.chat.disabled.muted(
                until: mute.until!.toLocal().toString().split('.').first,
              ),
      _ => null,
    };

    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: AppRadii.brMd,
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Text(l10n.title, style: AppText.bodyBold),
                const Spacer(),
                _OnlineCount(count: online),
              ],
            ),
          ),
          Container(height: 1, color: Palette.line),
          if (boards.isNotEmpty) ...[
            ChatChannelTabs(
              boards: boards,
              arenaOnline: online,
              selected: selected,
              onSelect: (number) => ref
                  .read(tournamentChatChannelProvider(_tournamentId).notifier)
                  .select(number),
            ),
            Container(height: 1, color: Palette.line),
          ],
          Expanded(
            child: ChatConversation(
              room: room,
              mentionCandidates: ref.watch(
                tournamentChatMentionCandidatesProvider(_tournamentId),
              ),
              disabledHint: disabledHint,
              isFilling: true,
            ),
          ),
        ],
      ),
    );
  }
}

/// `● N online` — how many people have the arena chat open, guests included.
///
/// A headcount, not a roster: nothing here says who is reading.
class _OnlineCount extends StatelessWidget {
  const _OnlineCount({required this._count});

  final int _count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(color: Palette.green, shape: .circle),
        ),
        const SizedBox(width: 6),
        Text(
          context.t.tournaments.chat.online(count: _count),
          style: AppText.captionFaint,
        ),
      ],
    );
  }
}

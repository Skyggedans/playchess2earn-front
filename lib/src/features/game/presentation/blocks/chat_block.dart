import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/chat/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// `chatpanel` — the in-game chat card. Players see the private players' room;
/// spectators see the shared spectators' room. Styled to sit beside the moves
/// history card.
class ChatBlock extends ConsumerWidget {
  const ChatBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;
    final isSpectator = gameState?.isSpectator ?? false;
    // No started game (hence no chat backend) exists while waiting, and there is
    // no opponent to receive messages — disable posting, keep the panel so any
    // system messages still show.
    final waiting = gameState?.status == GameStatus.waitingForOpponent;

    // A Tribunal mute silences every room, this one included — one confined to
    // the arena is worked around by opening a game — so the board says so too
    // rather than letting messages vanish into a refusal.
    final user = ref.watch(currentUserProvider).value;
    final mute = user?.mute;

    // A guest may watch and read the spectators' room but not post to it.
    // Nobody known yet counts as a guest, as in the Watch hub's chat: a field
    // that fails on send is worse than a line that corrects itself a frame
    // later. A player is never a guest — the seat needs an account.
    final isGuestSpectator = isSpectator && user == null;

    final mentionCandidates = [
      for (final nickname in [
        gameState?.whitePlayerNickname,
        gameState?.blackPlayerNickname,
      ])
        if (nickname != null) ChatMentionCandidate(nickname: nickname),
    ];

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
          _ChatHeader(
            spectators: isSpectator,
            // The rating in the category being played, from the player's seat
            // — the account's own is the fallback, not the first choice.
            seatRating: switch (gameState?.ownSide) {
              .white => gameState?.lobbyGame?.whitePlayer?.rating,
              .black => gameState?.lobbyGame?.blackPlayer?.rating,
              null => null,
            },
          ),
          Container(height: 1, color: Palette.line),
          ChatConversation(
            room: isSpectator
                ? ChatRoom.spectators(_gameId)
                : ChatRoom.game(_gameId),
            mentionCandidates: mentionCandidates,
            // The room keeps the line the server wrote while the board was
            // open; once somebody has sat down it is no longer true.
            hiddenSystemCodes: waiting
                ? const {}
                : const {'waitingForOpponent'},
            disabledHint: switch (mute) {
              final mute? =>
                mute.until == null
                    ? context.t.chat.disabled.mutedPermanently
                    : context.t.chat.disabled.muted(
                        until: mute.until!
                            .toLocal()
                            .toString()
                            .split('.')
                            .first,
                      ),
              _ when isGuestSpectator => context.t.chat.disabled.signIn,
              _ when waiting => context.t.game.chatWaiting,
              _ => null,
            },
          ),
        ],
      ),
    );
  }
}

/// `chat-head` — the spectators' room label, or the local player's identity:
/// avatar, nickname and rating.
class _ChatHeader extends ConsumerWidget {
  const _ChatHeader({required this._spectators, this._seatRating});

  final bool _spectators;
  final int? _seatRating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider).value;
    final rating = _seatRating ?? currentUser?.rating;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        spacing: 8,
        children: _spectators
            ? [
                const Icon(Icons.groups, size: 24, color: Palette.inkDim),
                Text(
                  context.t.chat.chatHeader.spectators,
                  style: AppText.bodyBold,
                ),
              ]
            : [
                UserAvatar(
                  avatarUrl: currentUser?.avatarUrl,
                  nickname: currentUser?.nickname,
                  size: 26,
                ),
                Flexible(
                  child: Text(
                    currentUser?.nickname ?? '',
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: AppText.bodyBold,
                  ),
                ),
                if (rating != null) UserRating(rating: rating),
              ],
      ),
    );
  }
}

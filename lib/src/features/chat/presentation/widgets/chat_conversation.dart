import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_input.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_mention_candidate.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_timeline.dart';

/// The chat body: the scrolling timeline above the input, sharing the
/// pending-reply state so the "Reply" action on a message pre-fills a quote in
/// the input.
class ChatConversation extends HookWidget {
  const ChatConversation({
    super.key,
    this.gameId,
    this.spectators = false,
    this.mentionCandidates = const [],
  });

  final String? gameId;
  final bool spectators;

  /// People the host offers for @mention (e.g. the game's players or a
  /// tournament roster).
  final List<ChatMentionCandidate> mentionCandidates;

  @override
  Widget build(BuildContext context) {
    final replyTo = useState<ChatMessage?>(null);

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        ChatTimeline(
          gameId: gameId,
          spectators: spectators,
          onReply: (message) => replyTo.value = message,
          mentionCandidates: mentionCandidates,
        ),
        Container(height: 1, color: Palette.line),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: ChatInput(
            gameId: gameId,
            spectators: spectators,
            replyTo: replyTo.value,
            onClearReply: () => replyTo.value = null,
            mentionCandidates: mentionCandidates,
          ),
        ),
      ],
    );
  }
}

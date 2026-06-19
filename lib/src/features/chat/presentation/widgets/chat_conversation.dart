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
    this._gameId,
    this._spectators = false,
    this._mentionCandidates = const [],
    this._disabledHint,
  });

  final String? _gameId;
  final bool _spectators;

  /// People the host offers for @mention (e.g. the game's players or a
  /// tournament roster).
  final List<ChatMentionCandidate> _mentionCandidates;

  /// When set, posting is disabled and this note replaces the input — the
  /// timeline (incl. any system messages) stays visible. Used e.g. while a game
  /// waits for an opponent, when there is no one to receive messages yet.
  final String? _disabledHint;

  @override
  Widget build(BuildContext context) {
    final replyTo = useState<ChatMessage?>(null);

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        ChatTimeline(
          gameId: _gameId,
          spectators: _spectators,
          onReply: (message) => replyTo.value = message,
          mentionCandidates: _mentionCandidates,
        ),
        Container(height: 1, color: Palette.line),
        if (_disabledHint case final hint?)
          _DisabledNote(hint: hint)
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: ChatInput(
              gameId: _gameId,
              spectators: _spectators,
              replyTo: replyTo.value,
              onClearReply: () => replyTo.value = null,
              mentionCandidates: _mentionCandidates,
            ),
          ),
      ],
    );
  }
}

/// Replaces the input while posting is disabled: a lock glyph and an
/// explanatory note, so the chat still reads as present (and keeps showing the
/// timeline) without offering a dead text field.
class _DisabledNote extends StatelessWidget {
  const _DisabledNote({required this._hint});

  final String _hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Row(
        spacing: 8,
        children: [
          const Icon(Icons.lock_outline, size: 15, color: Palette.inkFaint),
          Expanded(
            child: Text(
              _hint,
              style: AppText.caption.copyWith(color: Palette.inkDim),
            ),
          ),
        ],
      ),
    );
  }
}

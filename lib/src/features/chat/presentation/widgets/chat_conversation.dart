import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_input.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_mention_candidate.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_timeline.dart';

/// The chat body: the scrolling timeline above the input, sharing the
/// pending-reply state so the "Reply" action on a message pre-fills a quote in
/// the input.
class ChatConversation extends HookWidget {
  const ChatConversation({
    super.key,
    required this._room,
    this._mentionCandidates = const [],
    this._disabledHint,
    this._hiddenSystemCodes = const {},
    this._isFilling = false,
  });

  final ChatRoom _room;

  /// People the host offers for @mention (e.g. the game's players or a
  /// tournament roster).
  final List<ChatMentionCandidate> _mentionCandidates;

  /// When set, posting is disabled and this note replaces the input — the
  /// timeline (incl. any system messages) stays visible. Used e.g. while a game
  /// waits for an opponent, for a signed-out viewer, or while a mute stands.
  final String? _disabledHint;

  /// System lines the host has outlived — see [ChatTimeline].
  final Set<String> _hiddenSystemCodes;

  /// Whether the conversation should fill its parent instead of sizing to its
  /// content.
  ///
  /// False is the card in a scrolling page, which must not be unbounded. True
  /// is the tournament rail, which is given a height and has to use it. The
  /// difference is load-bearing: an `Expanded` inside an unbounded parent
  /// throws, and a capped timeline inside a tall rail leaves it half empty.
  final bool _isFilling;

  @override
  Widget build(BuildContext context) {
    final replyTo = useState<ChatMessage?>(null);

    final timeline = ChatTimeline(
      room: _room,
      onReply: (message) => replyTo.value = message,
      mentionCandidates: _mentionCandidates,
      hiddenSystemCodes: _hiddenSystemCodes,
      isFilling: _isFilling,
      isPostingEnabled: _disabledHint == null,
    );

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: _isFilling ? .max : .min,
      children: [
        if (_isFilling) Expanded(child: timeline) else timeline,
        Container(height: 1, color: Palette.line),
        if (_disabledHint case final hint?)
          _DisabledNote(hint: hint)
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: ChatInput(
              room: _room,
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

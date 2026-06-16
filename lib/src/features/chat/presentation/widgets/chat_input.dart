import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/rounded_input_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_mention_candidate.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_mentions.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// `chat-foot` — the @mention autocomplete and pending-reply banner above the
/// message field and the gold send button.
class ChatInput extends HookConsumerWidget {
  const ChatInput({
    super.key,
    this.gameId,
    this.spectators = false,
    this.replyTo,
    this.onClearReply,
    this.mentionCandidates = const [],
  });

  final String? gameId;
  final bool spectators;
  final ChatMessage? replyTo;
  final VoidCallback? onClearReply;

  /// Host-supplied people who can be @mentioned (e.g. the game's players or a
  /// tournament roster). Merged with everyone who has already posted.
  final List<ChatMentionCandidate> mentionCandidates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController();
    final mentionQuery = useState<String?>(null);
    final currentNickname = ref.watch(currentUserProvider).value?.nickname;
    final messagesAsync = ref.watch(
      chatControllerProvider(gameId, spectators: spectators),
    );

    final candidates = _buildCandidates(
      passed: mentionCandidates,
      messages: messagesAsync.value,
      exclude: currentNickname,
    );

    final query = mentionQuery.value;
    final suggestions = query == null
        ? const <ChatMentionCandidate>[]
        : candidates
              .where(
                (candidate) => candidate.nickname.toLowerCase().startsWith(
                  query.toLowerCase(),
                ),
              )
              .take(5)
              .toList();

    void send() {
      final text = controller.text.trim();

      if (text.isEmpty) return;

      ref
          .read(chatControllerProvider(gameId, spectators: spectators).notifier)
          .send(text, replyToId: replyTo?.id);
      controller.clear();
      mentionQuery.value = null;
      onClearReply?.call();
    }

    void pick(String nickname) {
      final completed = ChatMentions.completeTrailing(
        controller.text,
        nickname,
      );

      controller.value = TextEditingValue(
        text: completed,
        selection: TextSelection.collapsed(offset: completed.length),
      );
      mentionQuery.value = null;
    }

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        if (suggestions.isNotEmpty) ...[
          _MentionSuggestions(suggestions: suggestions, onPick: pick),
          const SizedBox(height: 8),
        ],
        if (replyTo != null) ...[
          _ReplyingTo(message: replyTo!, onCancel: onClearReply),
          const SizedBox(height: 8),
        ],
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: RoundedInputTheme(
                child: TextFormField(
                  controller: controller,
                  cursorColor: context.colorSchemePrimary,
                  decoration: InputDecoration(
                    hintText: context.t.chat.chatInput.startTyping,
                  ),
                  keyboardType: .multiline,
                  maxLines: null,
                  textInputAction: .send,
                  onChanged: (text) =>
                      mentionQuery.value = ChatMentions.trailingQuery(text),
                  onFieldSubmitted: (_) => send(),
                ),
              ),
            ),
            _SendButton(onPressed: send),
          ],
        ),
      ],
    );
  }

  /// Merge host candidates with the message senders, drop the local user and
  /// de-duplicate by nickname (senders win, carrying avatar/rating).
  List<ChatMentionCandidate> _buildCandidates({
    required List<ChatMentionCandidate> passed,
    required Iterable<ChatMessage>? messages,
    required String? exclude,
  }) {
    final senders = <ChatMentionCandidate>[
      for (final message in messages ?? const <ChatMessage>[])
        if (message.fromUser case final user?)
          ChatMentionCandidate(
            nickname: user.nickname,
            avatarUrl: user.avatarUrl,
            rating: user.rating,
          ),
    ];

    final byNickname = <String, ChatMentionCandidate>{
      for (final candidate in [...passed, ...senders])
        if (candidate.nickname != exclude) candidate.nickname: candidate,
    };

    return byNickname.values.toList();
  }
}

/// `cm-sugg` — the @mention autocomplete popover listing matching people.
class _MentionSuggestions extends StatelessWidget {
  const _MentionSuggestions({required this.suggestions, required this.onPick});

  final List<ChatMentionCandidate> suggestions;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.lineStrong),
        borderRadius: AppRadii.brMd,
      ),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 5),
            child: Text(
              context.t.chat.chatInput.mention.toUpperCase(),
              style: AppText.label.copyWith(fontSize: 9.5),
            ),
          ),
          for (final candidate in suggestions)
            _MentionRow(candidate: candidate, onTap: () => onPick(candidate.nickname)),
        ],
      ),
    );
  }
}

class _MentionRow extends StatelessWidget {
  const _MentionRow({required this.candidate, required this.onTap});

  final ChatMentionCandidate candidate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.brSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          spacing: 8,
          children: [
            UserAvatar(avatarUrl: candidate.avatarUrl, size: 18),
            Expanded(
              child: Text(
                candidate.nickname,
                overflow: .ellipsis,
                style: AppText.caption.copyWith(
                  fontWeight: .w800,
                  color: Palette.ink,
                ),
              ),
            ),
            if (candidate.rating != null) UserRating(rating: candidate.rating!),
          ],
        ),
      ),
    );
  }
}

/// `cq-pend` — the "Replying to …" banner with the quoted preview and a
/// cancel control.
class _ReplyingTo extends ConsumerWidget {
  const _ReplyingTo({required this.message, required this.onCancel});

  final ChatMessage message;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentNickname = ref.watch(currentUserProvider).value?.nickname;
    final author = message.fromUser?.nickname;
    final isMine = author != null && author == currentNickname;
    final who = isMine ? context.t.chat.chatTimeline.you : (author ?? '');

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
      decoration: BoxDecoration(
        color: Palette.ink.withValues(alpha: 0.05),
        border: const Border(left: BorderSide(color: Palette.yellow, width: 2)),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(4),
          topRight: AppRadii.sm,
          bottomLeft: Radius.circular(4),
          bottomRight: AppRadii.sm,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  '${context.t.chat.chatInput.replyingTo} $who',
                  style: AppText.caption.copyWith(
                    fontSize: 10.5,
                    fontWeight: .w900,
                    color: Palette.yellow,
                  ),
                ),
                Text(
                  message.content ?? '',
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: AppText.caption.copyWith(
                    fontSize: 12,
                    color: Palette.inkDim,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCancel,
            iconSize: 16,
            visualDensity: .compact,
            icon: const Icon(Icons.close, color: Palette.inkDim),
          ),
        ],
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.navy3,
      borderRadius: AppRadii.brSm,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppRadii.brSm,
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.send, size: 18, color: Palette.yellow),
        ),
      ),
    );
  }
}

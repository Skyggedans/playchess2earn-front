import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/chat/application/chat_error_provider.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';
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
    required this._room,
    this._replyTo,
    this._onClearReply,
    this._mentionCandidates = const [],
  });

  final ChatRoom _room;
  final ChatMessage? _replyTo;
  final VoidCallback? _onClearReply;

  /// Host-supplied people who can be @mentioned (e.g. the game's players or a
  /// tournament roster). Merged with everyone who has already posted.
  final List<ChatMentionCandidate> _mentionCandidates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController();
    final mentionQuery = useState<String?>(null);
    final currentNickname = ref.watch(currentUserProvider).value?.nickname;

    // A refusal is the server's answer to *this* person's last post, so it is
    // shown here, above the field they typed it in, and fades on its own.
    final refusal = useState<StompErrorCode?>(null);

    ref.listen(chatErrorsProvider, (_, next) {
      final error = next.value;

      if (error == null) return;

      refusal.value = error.code;
    });

    useEffect(() {
      if (refusal.value == null) return null;

      final timer = Timer(const Duration(seconds: 4), () {
        refusal.value = null;
      });

      return timer.cancel;
    }, [refusal.value]);

    final messagesAsync = ref.watch(chatControllerProvider(_room));

    final candidates = _buildCandidates(
      passed: _mentionCandidates,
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
          .read(chatControllerProvider(_room).notifier)
          .send(text, replyToId: _replyTo?.id);
      controller.clear();
      mentionQuery.value = null;
      _onClearReply?.call();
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
        if (refusal.value case final code?) ...[
          _Refusal(code: code),
          const SizedBox(height: 8),
        ],
        if (suggestions.isNotEmpty) ...[
          _MentionSuggestions(suggestions: suggestions, onPick: pick),
          const SizedBox(height: 8),
        ],
        if (_replyTo != null) ...[
          _ReplyingTo(message: _replyTo, onCancel: _onClearReply),
          const SizedBox(height: 8),
        ],
        Row(
          spacing: 8,
          children: [
            Expanded(
              // Fill / border / hover / cursor come from the global
              // inputDecorationTheme; only the light text color needs setting,
              // since the global textTheme is dark.
              child: TextFormField(
                controller: controller,
                style: AppText.body.copyWith(fontSize: 15, color: Palette.ink),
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
    final senders = (messages ?? const <ChatMessage>[])
        .expand(
          (message) => [
            if (message.fromUser case final user?)
              ChatMentionCandidate(
                nickname: user.nickname,
                avatarUrl: user.avatarUrl,
                rating: user.rating,
              ),
          ],
        )
        .toList();

    final byNickname = Map<String, ChatMentionCandidate>.fromEntries(
      [...passed, ...senders]
          .where((candidate) => candidate.nickname != exclude)
          .map((candidate) => MapEntry(candidate.nickname, candidate)),
    );

    return byNickname.values.toList();
  }
}

/// `cm-sugg` — the @mention autocomplete popover listing matching people.
class _MentionSuggestions extends StatelessWidget {
  const _MentionSuggestions({
    required this._suggestions,
    required this._onPick,
  });

  final List<ChatMentionCandidate> _suggestions;
  final ValueChanged<String> _onPick;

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
          ..._suggestions.map(
            (candidate) => _MentionRow(
              candidate: candidate,
              onTap: () => _onPick(candidate.nickname),
            ),
          ),
        ],
      ),
    );
  }
}

class _MentionRow extends StatelessWidget {
  const _MentionRow({required this._candidate, required this._onTap});

  final ChatMentionCandidate _candidate;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _onTap,
      borderRadius: AppRadii.brSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          spacing: 8,
          children: [
            UserAvatar(
              avatarUrl: _candidate.avatarUrl,
              nickname: _candidate.nickname,
              size: 18,
            ),
            Expanded(
              child: Text(
                _candidate.nickname,
                overflow: .ellipsis,
                style: AppText.caption.copyWith(
                  fontWeight: .w800,
                  color: Palette.ink,
                ),
              ),
            ),
            if (_candidate.rating != null)
              UserRating(rating: _candidate.rating!),
          ],
        ),
      ),
    );
  }
}

/// `cq-pend` — the "Replying to …" banner with the quoted preview and a
/// cancel control.
class _ReplyingTo extends ConsumerWidget {
  const _ReplyingTo({required this._message, required this._onCancel});

  final ChatMessage _message;
  final VoidCallback? _onCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentNickname = ref.watch(currentUserProvider).value?.nickname;
    final author = _message.fromUser?.nickname;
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
                  _message.content ?? '',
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
            onPressed: _onCancel,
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
  const _SendButton({required this._onPressed});

  final VoidCallback _onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.navy3,
      borderRadius: AppRadii.brSm,
      child: InkWell(
        onTap: _onPressed,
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

/// Why the last message was refused.
///
/// Rendered from the **code** rather than the server's prose — the same
/// discipline the system messages use — so the copy is localizable and stays
/// the client's to word. The server's message is the fallback for a code this
/// build does not know.
class _Refusal extends StatelessWidget {
  const _Refusal({required this.code});

  final StompErrorCode code;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.chat.errors;

    final text = switch (code) {
      .chatMessageEmpty => l10n.empty,
      .chatMessageTooLong => l10n.tooLong,
      .chatRateLimited => l10n.rateLimited,
      .chatMuted => l10n.muted,
      .chatDmNotAllowed => l10n.dmNotAllowed,
      .chatReplyUnavailable => l10n.replyUnavailable,
      _ => null,
    };

    if (text == null) return const SizedBox.shrink();

    return Row(
      spacing: 6,
      children: [
        const Icon(Icons.error_outline, size: 14, color: Palette.red),
        Expanded(
          child: Text(
            text,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ),
      ],
    );
  }
}

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_quote.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_mention_candidate.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_mentions.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// `chat-body` — the scrolling list of messages, or the centered "no messages"
/// invitation when the conversation hasn't started yet.
class ChatTimeline extends HookConsumerWidget {
  const ChatTimeline({
    super.key,
    this.gameId,
    this.spectators = false,
    this.onReply,
    this.mentionCandidates = const [],
  });

  final String? gameId;
  final bool spectators;
  final ValueChanged<ChatMessage>? onReply;

  /// Host-supplied people who can be @mentioned — used (together with the
  /// people who have posted) to recognise mentions when highlighting text.
  final List<ChatMentionCandidate> mentionCandidates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messagesAsync = ref.watch(
      chatControllerProvider(gameId, spectators: spectators),
    );

    final currentUser = ref.watch(currentUserProvider).value;

    return Container(
      constraints: const BoxConstraints(minHeight: 90, maxHeight: 220),
      padding: const EdgeInsets.all(14),
      child: switch (messagesAsync) {
        AsyncData(value: final messages) when messages.isNotEmpty =>
          _MessageList(
            messages: messages,
            currentUserId: currentUser?.id,
            currentNickname: currentUser?.nickname,
            knownNicknames: {
              for (final candidate in mentionCandidates) candidate.nickname,
              for (final message in messages) ?message.fromUser?.nickname,
            },
            onReply: onReply,
          ),
        AsyncData() || AsyncError() => _EmptyChat(spectators: spectators),
        _ => const Center(
          child: SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      },
    );
  }
}

class _MessageList extends HookWidget {
  const _MessageList({
    required this.messages,
    required this.currentUserId,
    required this.currentNickname,
    required this.knownNicknames,
    required this.onReply,
  });

  final IList<ChatMessage> messages;
  final int? currentUserId;
  final String? currentNickname;
  final Set<String> knownNicknames;
  final ValueChanged<ChatMessage>? onReply;

  @override
  Widget build(BuildContext context) {
    final scrollController = useScrollController();

    // Keep the newest message in view as the conversation grows.
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scrollController.hasClients) {
          scrollController.jumpTo(scrollController.position.maxScrollExtent);
        }
      });

      return null;
    }, [messages.length]);

    return ListView.separated(
      controller: scrollController,
      shrinkWrap: true,
      itemCount: messages.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _MessageRow(
        message: messages[index],
        isOwn: messages[index].fromUser?.id == currentUserId,
        currentNickname: currentNickname,
        knownNicknames: knownNicknames,
        onReply: onReply,
      ),
    );
  }
}

/// `cmsg` — a single message: an optional sender header and quote, the bubble
/// with the text, and a footer with the time and (on hover) a reply action.
class _MessageRow extends HookWidget {
  const _MessageRow({
    required this.message,
    required this.isOwn,
    required this.currentNickname,
    required this.knownNicknames,
    required this.onReply,
  });

  final ChatMessage message;
  final bool isOwn;
  final String? currentNickname;
  final Set<String> knownNicknames;
  final ValueChanged<ChatMessage>? onReply;

  @override
  Widget build(BuildContext context) {
    final hovered = useState(false);
    final sender = message.fromUser?.nickname;
    final time = message.createdAt;
    final canReply = !isOwn && onReply != null;

    return MouseRegion(
      onEnter: (_) => hovered.value = true,
      onExit: (_) => hovered.value = false,
      child: Column(
        crossAxisAlignment: isOwn ? .end : .start,
        children: [
          if (!isOwn && sender != null) ...[
            Row(
              mainAxisSize: .min,
              spacing: 6,
              children: [
                UserAvatar(avatarUrl: message.fromUser?.avatarUrl, size: 20),
                Text(
                  sender,
                  style: AppText.caption.copyWith(
                    fontWeight: .w800,
                    fontSize: 12,
                    color: Palette.yellow,
                  ),
                ),
                if (message.fromUser?.rating case final rating?)
                  UserRating(rating: rating),
              ],
            ),
            const SizedBox(height: 4),
          ],
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.84,
            ),
            child: _Bubble(
              message: message,
              isOwn: isOwn,
              currentNickname: currentNickname,
              knownNicknames: knownNicknames,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: .min,
            mainAxisAlignment: isOwn ? .end : .start,
            spacing: 8,
            children: [
              if (canReply && hovered.value)
                _ReplyButton(onTap: () => onReply!(message)),
              if (time != null)
                Text(
                  DateFormat.Hm().format(time.toLocal()),
                  style: AppText.caption.copyWith(
                    fontSize: 10.5,
                    color: Palette.inkFaint,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// `bub` — the message body; gold balloon with dark-navy text for own
/// messages, a raised navy panel for everyone else.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.isOwn,
    required this.currentNickname,
    required this.knownNicknames,
  });

  final ChatMessage message;
  final bool isOwn;
  final String? currentNickname;
  final Set<String> knownNicknames;

  @override
  Widget build(BuildContext context) {
    final quote = message.quote;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: isOwn ? Palette.yellow : Palette.navy3,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(14),
          topRight: const Radius.circular(14),
          bottomLeft: Radius.circular(isOwn ? 14 : 3),
          bottomRight: Radius.circular(isOwn ? 3 : 14),
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          if (quote != null) ...[
            _QuoteBlock(quote: quote, onGold: isOwn),
            const SizedBox(height: 6),
          ],
          _MessageText(
            text: message.content ?? '',
            isOwn: isOwn,
            currentNickname: currentNickname,
            knownNicknames: knownNicknames,
          ),
        ],
      ),
    );
  }
}

/// Renders message text with `@mentions` highlighted — gold on a dark bubble,
/// dark-navy on the gold balloon; a mention of the local user is emphasised
/// with a tinted background. Mentions are resolved against [knownNicknames] so
/// handles containing spaces are matched whole.
class _MessageText extends StatelessWidget {
  const _MessageText({
    required this.text,
    required this.isOwn,
    required this.currentNickname,
    required this.knownNicknames,
  });

  final String text;
  final bool isOwn;
  final String? currentNickname;
  final Set<String> knownNicknames;

  @override
  Widget build(BuildContext context) {
    final base = AppText.caption.copyWith(
      color: isOwn ? Palette.navy1 : Palette.ink,
      height: 1.4,
    );

    final mentionColor = isOwn ? Palette.navy1 : Palette.yellow;
    final me = currentNickname?.toLowerCase();

    return Text.rich(
      TextSpan(
        children: [
          for (final segment in ChatMentions.resolve(text, knownNicknames))
            if (segment.mentioned case final mentioned?)
              TextSpan(
                text: segment.text,
                style: base.copyWith(
                  fontWeight: .w800,
                  color: mentionColor,
                  backgroundColor: mentioned.toLowerCase() == me
                      ? Palette.yellowFill20
                      : null,
                ),
              )
            else
              TextSpan(text: segment.text),
        ],
      ),
      style: base,
    );
  }
}

/// `cquote` — the quoted snippet rendered inside a reply: sender handle over a
/// truncated preview, with an accent left border.
class _QuoteBlock extends ConsumerWidget {
  const _QuoteBlock({required this.quote, required this.onGold});

  final ChatQuote quote;
  final bool onGold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentNickname = ref.watch(currentUserProvider).value?.nickname;
    final isMine = quote.who != null && quote.who == currentNickname;
    final who = isMine ? context.t.chat.chatTimeline.you : (quote.who ?? '');
    final accent = onGold ? Palette.navy1 : Palette.yellow;
    final textColor = onGold ? Palette.navy1 : Palette.inkDim;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      decoration: BoxDecoration(
        color: onGold
            ? Palette.navy1.withValues(alpha: 0.12)
            : Palette.ink.withValues(alpha: 0.05),
        border: Border(left: BorderSide(color: accent, width: 2)),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(4),
          topRight: AppRadii.sm,
          bottomLeft: Radius.circular(4),
          bottomRight: AppRadii.sm,
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(
            who,
            style: AppText.caption.copyWith(
              fontSize: 10.5,
              fontWeight: .w900,
              color: accent,
            ),
          ),
          Text(
            quote.text ?? '',
            maxLines: 1,
            overflow: .ellipsis,
            style: AppText.caption.copyWith(fontSize: 12, color: textColor),
          ),
        ],
      ),
    );
  }
}

/// `creply` — the hover-revealed "quote this message" action.
class _ReplyButton extends StatelessWidget {
  const _ReplyButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.brSm,
      child: Row(
        mainAxisSize: .min,
        spacing: 3,
        children: [
          const Icon(Icons.reply, size: 12, color: Palette.inkFaint),
          Text(
            context.t.chat.chatTimeline.reply,
            style: AppText.caption.copyWith(
              fontSize: 10.5,
              fontWeight: .w800,
              color: Palette.inkFaint,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.spectators});

  final bool spectators;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.chat.chatTimeline;

    return Center(
      child: Column(
        mainAxisSize: .min,
        children: [
          Text(
            l10n.empty,
            textAlign: .center,
            style: AppText.h3.copyWith(fontSize: 16, color: Palette.yellow),
          ),
          const SizedBox(height: 2),
          Text(
            spectators ? l10n.spectatorsEmpty : l10n.wishAGoodGame,
            textAlign: .center,
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}

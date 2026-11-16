import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_quote.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';
import 'package:playchess2earn/src/features/chat/domain/enums/chat_message_type.dart';
import 'package:playchess2earn/src/features/chat/presentation/dialogs/report_message_dialog.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_mention_candidate.dart';
import 'package:playchess2earn/src/features/chat/presentation/widgets/chat_mentions.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/blocks.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// `chat-body` — the scrolling list of messages, or the centered "no messages"
/// invitation when the conversation hasn't started yet.
class ChatTimeline extends HookConsumerWidget {
  const ChatTimeline({
    super.key,
    required this._room,
    this._onReply,
    this._mentionCandidates = const [],
    this._hiddenSystemCodes = const {},
    this._isFilling = false,
    this._isPostingEnabled = true,
  });

  final ChatRoom _room;
  final ValueChanged<ChatMessage>? _onReply;

  /// Whether the viewer may post here — the empty players' room offers its
  /// quick reactions only then, as a chip that cannot send is a dead button.
  final bool _isPostingEnabled;

  /// Host-supplied people who can be @mentioned — used (together with the
  /// people who have posted) to recognise mentions when highlighting text.
  final List<ChatMentionCandidate> _mentionCandidates;

  /// System lines that have stopped being true and are left out.
  ///
  /// The server writes a line into the room and never takes it back, so the
  /// host that knows the state names the codes it has outlived: a game that
  /// has begun no longer says it is waiting for an opponent.
  final Set<String> _hiddenSystemCodes;

  /// Fill the parent rather than sizing to content — see
  /// [ChatConversation] for why the two modes both have to exist.
  final bool _isFilling;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The players the viewer has blocked: their messages are left out of the
    // rooms everybody shares, which a block on the server cannot reach — the
    // room is the same for everyone in it (EG-734).
    final blockedIds = ref.watch(blockedUserIdsProvider);

    final messagesAsync = ref
        .watch(chatControllerProvider(_room))
        .whenData(
          (messages) => _hiddenSystemCodes.isEmpty && blockedIds.isEmpty
              ? messages
              : messages
                    .where(
                      (message) =>
                          !_hiddenSystemCodes.contains(message.systemCode) &&
                          !blockedIds.contains(message.fromUser?.id),
                    )
                    .toIList(),
        );

    final currentUser = ref.watch(currentUserProvider).value;

    return Container(
      constraints: _isFilling
          ? const BoxConstraints.expand()
          : const BoxConstraints(minHeight: 90, maxHeight: 220),
      padding: const EdgeInsets.all(14),
      child: switch (messagesAsync) {
        AsyncData(value: final messages) when messages.isNotEmpty =>
          _MessageList(
            messages: messages,
            currentUserId: currentUser?.id,
            currentNickname: currentUser?.nickname,
            knownNicknames: {
              for (final candidate in _mentionCandidates) candidate.nickname,
              for (final message in messages) ?message.fromUser?.nickname,
            },
            onReply: _onReply,
            // Only a direct thread has a cursor behind it. The public rooms
            // are a fixed newest-N snapshot, so offering them a "load older"
            // would be a button that can only ever return nothing.
            onLoadOlder: _room is DirectChatRoom
                ? ref.read(chatControllerProvider(_room).notifier).loadOlder
                : null,
          ),
        AsyncData() || AsyncError() => _EmptyChat(
          room: _room,
          isPostingEnabled: _isPostingEnabled,
        ),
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
    required this._messages,
    required this._currentUserId,
    required this._currentNickname,
    required this._knownNicknames,
    required this._onReply,
    this._onLoadOlder,
  });

  final IList<ChatMessage> _messages;
  final int? _currentUserId;
  final String? _currentNickname;
  final Set<String> _knownNicknames;
  final ValueChanged<ChatMessage>? _onReply;

  /// Fetches one page above the top of the list, and answers whether there was
  /// one. Null in a room with no cursor behind it.
  final Future<bool> Function()? _onLoadOlder;

  @override
  Widget build(BuildContext context) {
    final scrollController = useScrollController();
    final isLoadingOlder = useState(false);
    final hasOlder = useState(true);

    final hasHeader = _onLoadOlder != null && hasOlder.value;

    // Keep the newest message in view as the conversation grows — keyed off
    // the newest message rather than the count, because a prepended older page
    // changes the count too, and jumping to the bottom is the one thing
    // somebody who just asked for older messages did not want.
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scrollController.hasClients) {
          scrollController.jumpTo(scrollController.position.maxScrollExtent);
        }
      });

      return null;
    }, [_messages.lastOrNull?.id ?? _messages.length]);

    Future<void> loadOlder() async {
      isLoadingOlder.value = true;

      try {
        hasOlder.value = await _onLoadOlder!();
      } catch (_) {
        // Leave the affordance in place: a failed fetch is worth retrying,
        // unlike an empty one.
      } finally {
        isLoadingOlder.value = false;
      }
    }

    return ListView.separated(
      controller: scrollController,
      shrinkWrap: true,
      itemCount: _messages.length + (hasHeader ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (hasHeader && index == 0) {
          return _LoadOlderRow(
            isLoading: isLoadingOlder.value,
            onPressed: loadOlder,
          );
        }

        final message = _messages[index - (hasHeader ? 1 : 0)];

        if (message.type == ChatMessageType.system) {
          return _SystemRow(message: message);
        }

        return _MessageRow(
          message: message,
          isOwn: message.fromUser?.id == _currentUserId,
          currentNickname: _currentNickname,
          knownNicknames: _knownNicknames,
          onReply: _onReply,
        );
      },
    );
  }
}

/// The way back through a thread longer than one page.
///
/// Item zero of the list rather than a floating control, so it scrolls with the
/// content and costs the rooms that never show it nothing.
class _LoadOlderRow extends StatelessWidget {
  const _LoadOlderRow({required this._isLoading, required this._onPressed});

  final bool _isLoading;
  final Future<void> Function() _onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: _isLoading ? null : _onPressed,
        child: Text(
          context.t.chat.chatTimeline.loadOlder,
          style: AppText.caption.copyWith(color: Palette.inkDim),
        ),
      ),
    );
  }
}

/// A centered, muted status line for SYSTEM messages (e.g. "Waiting for an
/// opponent to join…") — no sender, avatar or bubble, so it reads as an
/// announcement rather than a participant's message.
class _SystemRow extends StatelessWidget {
  const _SystemRow({required this._message});

  final ChatMessage _message;

  /// Render the localized text from the message's [ChatMessage.systemCode] and
  /// params. Falls back to the server-rendered [ChatMessage.content] when the
  /// code is unknown (e.g. this client is older than the backend). Parameterized
  /// codes pass values through, e.g.
  /// `l10n.playerJoined(nickname: _message.params['nickname'] ?? '')`.
  String _resolve(BuildContext context) {
    final l10n = context.t.chat.system;

    return switch (_message.systemCode) {
      'waitingForOpponent' => l10n.waitingForOpponent,
      _ => _message.content ?? '',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: Palette.navy1,
          borderRadius: AppRadii.brSm,
        ),
        child: Text(
          _resolve(context),
          textAlign: .center,
          style: AppText.caption.copyWith(
            fontSize: 11.5,
            color: Palette.inkFaint,
          ),
        ),
      ),
    );
  }
}

/// `cmsg` — a single message: an optional sender header and quote, the bubble
/// with the text, and a footer with the time and (on hover) a reply action.
class _MessageRow extends HookWidget {
  const _MessageRow({
    required this._message,
    required this._isOwn,
    required this._currentNickname,
    required this._knownNicknames,
    required this._onReply,
  });

  final ChatMessage _message;
  final bool _isOwn;
  final String? _currentNickname;
  final Set<String> _knownNicknames;
  final ValueChanged<ChatMessage>? _onReply;

  @override
  Widget build(BuildContext context) {
    final hovered = useState(false);
    final sender = _message.fromUser?.nickname;
    final time = _message.createdAt;
    final canReply = !_isOwn && _onReply != null;

    // Reportable only when there is somebody to accuse and it is not you: a
    // SYSTEM message has no author, and reporting yourself wastes a review.
    final canReport = !_isOwn && sender != null;

    return MouseRegion(
      onEnter: (_) => hovered.value = true,
      onExit: (_) => hovered.value = false,
      child: Column(
        crossAxisAlignment: _isOwn ? .end : .start,
        children: [
          if (!_isOwn && sender != null) ...[
            Row(
              mainAxisSize: .min,
              spacing: 6,
              children: [
                UserAvatar(
                  avatarUrl: _message.fromUser?.avatarUrl,
                  nickname: sender,
                  size: 20,
                ),
                Text(
                  sender,
                  style: AppText.caption.copyWith(
                    fontWeight: .w800,
                    fontSize: 12,
                    color: Palette.yellow,
                  ),
                ),
                if (_message.fromUser?.rating case final rating?)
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
              message: _message,
              isOwn: _isOwn,
              currentNickname: _currentNickname,
              knownNicknames: _knownNicknames,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: .min,
            mainAxisAlignment: _isOwn ? .end : .start,
            spacing: 8,
            children: [
              if (canReply && hovered.value)
                _ReplyButton(onTap: () => _onReply(_message)),
              if (canReport && hovered.value)
                _ReportButton(
                  onTap: () =>
                      showReportMessageDialog(context, message: _message),
                ),
              if (time != null)
                Text(
                  DateFormat.Hm(appDateLocale).format(time.toLocal()),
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
    required this._message,
    required this._isOwn,
    required this._currentNickname,
    required this._knownNicknames,
  });

  final ChatMessage _message;
  final bool _isOwn;
  final String? _currentNickname;
  final Set<String> _knownNicknames;

  @override
  Widget build(BuildContext context) {
    final quote = _message.quote;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: _isOwn ? Palette.yellow : Palette.navy3,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(14),
          topRight: const Radius.circular(14),
          bottomLeft: Radius.circular(_isOwn ? 14 : 3),
          bottomRight: Radius.circular(_isOwn ? 3 : 14),
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          if (quote != null) ...[
            _QuoteBlock(quote: quote, onGold: _isOwn),
            const SizedBox(height: 6),
          ],
          _MessageText(
            text: _message.content ?? '',
            isOwn: _isOwn,
            currentNickname: _currentNickname,
            knownNicknames: _knownNicknames,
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
    required this._text,
    required this._isOwn,
    required this._currentNickname,
    required this._knownNicknames,
  });

  final String _text;
  final bool _isOwn;
  final String? _currentNickname;
  final Set<String> _knownNicknames;

  @override
  Widget build(BuildContext context) {
    final base = AppText.caption.copyWith(
      color: _isOwn ? Palette.navy1 : Palette.ink,
      height: 1.4,
    );

    final mentionColor = _isOwn ? Palette.navy1 : Palette.yellow;
    final me = _currentNickname?.toLowerCase();

    return Text.rich(
      TextSpan(
        children: [
          for (final segment in ChatMentions.resolve(_text, _knownNicknames))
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
  const _QuoteBlock({required this._quote, required this._onGold});

  final ChatQuote _quote;
  final bool _onGold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentNickname = ref.watch(currentUserProvider).value?.nickname;
    final isMine = _quote.who != null && _quote.who == currentNickname;
    final who = isMine ? context.t.chat.chatTimeline.you : (_quote.who ?? '');
    final accent = _onGold ? Palette.navy1 : Palette.yellow;
    final textColor = _onGold ? Palette.navy1 : Palette.inkDim;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      decoration: BoxDecoration(
        color: _onGold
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
            _quote.text ?? '',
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
  const _ReplyButton({required this._onTap});

  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _onTap,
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
  const _EmptyChat({required this._room, required this._isPostingEnabled});

  final ChatRoom _room;
  final bool _isPostingEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.chat.chatTimeline;

    // Only the players' room: the openers are what one player says to the
    // other, and read oddly from a spectator, an arena or a friend.
    final hasQuickReactions = _room is GameChatRoom && _isPostingEnabled;

    // Scrolls rather than overflowing: on a narrow card the chips wrap onto
    // rows the capped timeline does not always have room for.
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: .min,
          spacing: 12,
          children: [
            EmptyState(
              title: l10n.empty,
              subtitle: switch (_room) {
                SpectatorChatRoom() => l10n.spectatorsEmpty,
                TournamentChatRoom() => l10n.arenaEmpty,
                DirectChatRoom() => l10n.directEmpty,
                _ => l10n.wishAGoodGame,
              },
              padding: EdgeInsets.zero,
            ),
            if (hasQuickReactions) _QuickReactions(room: _room),
          ],
        ),
      ),
    );
  }
}

/// `quick-reacts` — one-tap openers under the empty players' room, each
/// posting its own words as a message.
class _QuickReactions extends ConsumerWidget {
  const _QuickReactions({required this._room});

  final ChatRoom _room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.chat.chatTimeline.quickReactions;

    return Wrap(
      alignment: .center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final reaction in [
          l10n.goodLuck,
          l10n.haveFun,
          l10n.niceMove,
          l10n.gg,
        ])
          ActionChip(
            label: Text(
              reaction,
              style: AppText.caption.copyWith(
                fontWeight: .w800,
                color: Palette.ink,
              ),
            ),
            backgroundColor: Palette.navy3,
            side: const BorderSide(color: Palette.lineStrong),
            shape: const StadiumBorder(),
            visualDensity: .compact,
            materialTapTargetSize: .shrinkWrap,
            onPressed: () =>
                ref.read(chatControllerProvider(_room).notifier).send(reaction),
          ),
      ],
    );
  }
}

/// The hover-revealed "report this message" action.
///
/// Hidden for your own messages and for system notes — the first has nobody to
/// accuse but yourself, the second has no author at all — so the flag only ever
/// appears where it can actually do something.
class _ReportButton extends StatelessWidget {
  const _ReportButton({required this._onTap});

  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _onTap,
      borderRadius: AppRadii.brSm,
      child: Row(
        mainAxisSize: .min,
        spacing: 3,
        children: [
          const Icon(Icons.flag_outlined, size: 12, color: Palette.inkFaint),
          Text(
            context.t.chat.report.action,
            style: AppText.caption.copyWith(
              fontSize: 10.5,
              color: Palette.inkFaint,
            ),
          ),
        ],
      ),
    );
  }
}

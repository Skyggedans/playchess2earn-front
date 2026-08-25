import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/chat/integration/providers.dart';
import 'package:playchess2earn/src/features/chat/integration/widgets.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// One thread.
///
/// Almost nothing: `ChatConversation` already draws a timeline, a composer, the
/// reply/quote affordance, the report menu, the mute hint and the rate-limit
/// banner — a direct thread is a room like any other, so all of that arrives by
/// pointing it at [ChatRoom.direct]. What it does not draw is who the room is
/// with, which in a public room is obvious and here is the whole context.
class ConversationPage extends HookConsumerWidget {
  const ConversationPage({super.key, required this.conversationId});

  final int conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.messages;
    final viewer = ref.watch(currentUserProvider).value;
    final viewerId = viewer?.id;

    final room = viewerId == null
        ? null
        : ChatRoom.direct(conversationId, viewerId);

    // The thread's own room, so this rides the subscription the timeline inside
    // `ChatConversation` already holds — same Freezed key, same provider, no
    // second socket and no second history fetch.
    final messages = room == null
        ? null
        : ref.watch(chatControllerProvider(room)).value;

    // The newest line from the OTHER side. Keying the effect on its id is what
    // marks the thread read again when a message lands while it is open —
    // without firing on the viewer's own sends, or on the rebuilds a live room
    // produces anyway.
    final lastInboundId = messages
        ?.lastWhereOrNull(
          (message) => switch (message.fromUser?.id) {
            final id? => id != viewerId,
            _ => false,
          },
        )
        ?.id;

    final other = ref
        .watch(conversationSummaryProvider(conversationId))
        .value
        ?.otherUser;

    // Opening the thread is reading it, and so is reading it while it is open:
    // the bell row about it is deleted server-side on the same event, so
    // leaving it unread here would make the badge disagree with what is on
    // screen.
    useEffect(() {
      if (viewerId == null) return null;

      Future.microtask(
        () => ref
            .read(messagesActionsProvider.notifier)
            .markRead(conversationId: conversationId),
      );

      return null;
    }, [conversationId, viewerId, lastInboundId]);

    if (room == null) {
      return ColoredBox(
        color: Palette.navy1,
        child: Center(
          child: Text(
            t.cantOpen,
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
        ),
      );
    }

    return ColoredBox(
      color: Palette.navy1,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppLayout.contentSidePadding,
              20,
              AppLayout.contentSidePadding,
              AppLayout.contentBottomPadding,
            ),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                _RecipientHeader(user: other),
                const SizedBox(height: 14),
                Expanded(child: ChatConversation(room: room, isFilling: true)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Who the thread is with — name, avatar, and a way to their profile.
///
/// Nullable because the inbox may still be in flight, and because a thread past
/// the server's inbox window is not in it at all. The em dash is the same
/// placeholder the inbox row uses, and [ProfileLink] leaves it untappable
/// rather than offering a link to nowhere.
class _RecipientHeader extends StatelessWidget {
  const _RecipientHeader({required this._user});

  final User? _user;

  @override
  Widget build(BuildContext context) {
    final nickname = _user?.nickname ?? '—';

    return ProfileLink(
      nickname: nickname,
      child: Row(
        children: [
          TileAvatar(name: nickname, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              nickname,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodyBold,
            ),
          ),
        ],
      ),
    );
  }
}

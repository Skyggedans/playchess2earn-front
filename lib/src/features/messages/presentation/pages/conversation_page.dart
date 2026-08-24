import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/chat/integration/widgets.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// One thread.
///
/// Almost nothing: `ChatConversation` already draws a timeline, a composer, the
/// reply/quote affordance, the report menu, the mute hint and the rate-limit
/// banner — a direct thread is a room like any other, so all of that arrives by
/// pointing it at [ChatRoom.direct].
class ConversationPage extends HookConsumerWidget {
  const ConversationPage({super.key, required this.conversationId});

  final int conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.messages;
    final viewer = ref.watch(currentUserProvider).value;
    final viewerId = viewer?.id;

    // Opening the thread is reading it: the bell row about it is deleted
    // server-side on the same event, so leaving it unread here would make the
    // badge disagree with what is on screen.
    useEffect(() {
      if (viewerId == null) return null;

      Future.microtask(
        () => ref
            .read(messagesActionsProvider.notifier)
            .markRead(conversationId: conversationId),
      );

      return null;
    }, [conversationId, viewerId]);

    if (viewerId == null) {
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
            child: ChatConversation(
              room: ChatRoom.direct(conversationId, viewerId),
              isFilling: true,
            ),
          ),
        ),
      ),
    );
  }
}

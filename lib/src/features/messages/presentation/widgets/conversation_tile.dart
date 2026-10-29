import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// One inbox row: who, what they last said, and how much of it is unread.
class ConversationTile extends StatelessWidget {
  const ConversationTile({
    super.key,
    required this.conversation,
    required this.onOpen,
  });

  final ConversationSummary conversation;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final isUnread = conversation.unreadCount > 0;

    // Its own Material, so the ripple works wherever the row is mounted rather
    // than only inside a host that happens to provide one.
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Material(
        color: isUnread ? Palette.navy3 : Palette.navy2,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: _TileBody(conversation: conversation, isUnread: isUnread),
          ),
        ),
      ),
    );
  }
}

class _TileBody extends StatelessWidget {
  const _TileBody({required this.conversation, required this.isUnread});

  final ConversationSummary conversation;
  final bool isUnread;

  @override
  Widget build(BuildContext context) {
    final t = context.t.messages;
    final nickname = conversation.otherUser?.nickname ?? '—';
    final at = conversation.lastMessageAt;

    return Row(
      children: [
        TileAvatar(
          name: nickname,
          imageUrl: conversation.otherUser?.avatarUrl,
          size: 40,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      nickname,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyBold,
                    ),
                  ),
                  if (at != null)
                    Text(
                      DateFormat.MMMd(appDateLocale).format(at),
                      style: AppText.caption.copyWith(color: Palette.inkFaint),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                // A thread opened from a profile and never written in is a real
                // state, and an empty line reads as a bug.
                conversation.lastMessagePreview ?? t.noPreview,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(
                  color: isUnread ? Palette.ink : Palette.inkDim,
                ),
              ),
            ],
          ),
        ),
        if (isUnread) ...[
          const SizedBox(width: 10),
          _UnreadPill(count: conversation.unreadCount),
        ],
      ],
    );
  }
}

class _UnreadPill extends StatelessWidget {
  const _UnreadPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Palette.yellowFill16,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count',
        style: AppText.label.copyWith(fontSize: 11, color: Palette.yellow),
      ),
    );
  }
}

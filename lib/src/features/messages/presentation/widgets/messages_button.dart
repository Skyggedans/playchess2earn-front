import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';

/// The inbox icon in the header, with its unread badge.
///
/// Mirrors the notifications bell: it opens a page rather than a dropdown,
/// because a conversation is a place you go rather than something you glance at.
class MessagesButton extends ConsumerWidget {
  const MessagesButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadMessagesCountProvider).value ?? 0;

    return IconButton(
      tooltip: context.t.messages.openInbox,
      onPressed: () => context.go('/messages'),
      icon: Stack(
        clipBehavior: .none,
        children: [
          const Icon(Icons.mail_outline_rounded),
          if (unread > 0)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Palette.yellow,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  unread > 99 ? '99+' : '$unread',
                  style: AppText.label.copyWith(
                    fontSize: 9,
                    color: Palette.onPrimary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/messages/presentation/widgets/conversation_tile.dart';

/// The inbox.
///
/// A body rather than a Scaffold, like every other page inside the shell: the
/// app bar and the navigation belong to the shell, not here.
class MessagesPage extends ConsumerWidget {
  const MessagesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.messages;

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.contentSidePadding,
                28,
                AppLayout.contentSidePadding,
                AppLayout.contentBottomPadding,
              ),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  Text(t.title, style: AppText.display.copyWith(fontSize: 28)),
                  const SizedBox(height: 6),
                  Text(
                    t.subtitle,
                    style: AppText.body.copyWith(color: Palette.inkDim),
                  ),
                  const SizedBox(height: 18),
                  ref
                      .watch(conversationsProvider)
                      .when(
                        data: (conversations) => conversations.isEmpty
                            ? _Note(title: t.empty, body: t.emptyBody)
                            : Column(
                                crossAxisAlignment: .stretch,
                                children: [
                                  for (final conversation in conversations)
                                    ConversationTile(
                                      conversation: conversation,
                                      onOpen: () => context.go(
                                        '/messages/${conversation.id}',
                                      ),
                                    ),
                                ],
                              ),
                        loading: () => const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                        error: (_, _) => _Note(title: t.cantLoad, body: ''),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        children: [
          Text(title, style: AppText.bodyBold, textAlign: .center),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: .center,
              style: AppText.caption.copyWith(color: Palette.inkDim),
            ),
          ],
        ],
      ),
    );
  }
}

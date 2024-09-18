import 'package:flutter/material.dart' hide NavigationBar;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/components/chat/chat.dart';
import 'package:playchess2earn/src/components/user/user.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class GameChatCard extends HookConsumerWidget {
  const GameChatCard({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(authControllerProvider);

    return Card(
      color: context.appColors.backgroundSwatch.shade700,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                UserTag(
                  user: authUserAsync.requireValue!,
                ),
              ],
            ),
          ),
          const Divider(),
          Container(
            constraints: const BoxConstraints(
              minHeight: 100,
            ),
            decoration: BoxDecoration(
              color: context.appColors.backgroundSwatch.shade800,
            ),
            child: ChatTimeline(
              gameId: gameId,
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(10),
            child: ChatInput(
              gameId: gameId,
            ),
          ),
        ],
      ),
    );
  }
}

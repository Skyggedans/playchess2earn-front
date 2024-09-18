import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class ChatTimeline extends ConsumerWidget {
  const ChatTimeline({
    super.key,
    this.gameId,
  });

  final String? gameId;

  Widget _buildEmptyText(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.chatTimeline_empty,
          style: context.bodyMediumTextStyle,
        ),
        Text(
          context.l10n.chatTimeline_wishAGoodGame,
          style: context.bodySmallTextStyle,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatStateAsync = ref.watch(chatControllerProvider(gameId));

    return switch (chatStateAsync) {
      AsyncLoading() => const Center(
          child: CircularProgressIndicator(),
        ),
      AsyncData(value: final messages) => ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: 100,
          ),
          child: messages.isNotEmpty
              ? ListView.builder(
                  shrinkWrap: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) =>
                      Text(messages[index].content ?? ''),
                )
              : Center(
                  child: _buildEmptyText(context),
                ),
        ),
      _ => const SizedBox.shrink(),
    };
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class ChatInput extends HookConsumerWidget {
  const ChatInput({
    super.key,
    this.gameId,
  });

  final String? gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController(text: '');

    return Row(
      children: [
        Expanded(
          child: RoundedInputTheme(
            child: TextFormField(
              controller: controller,
              cursorColor: context.colorSchemePrimary,
              decoration: InputDecoration(
                hintText: context.l10n.chatInput_startTyping,
              ),
              keyboardType: TextInputType.multiline,
              maxLines: null,
            ),
          ),
        ),
        const Spacer8(),
        IconButton(
          onPressed: () {
            ref
                .read(chatControllerProvider(gameId).notifier)
                .send(controller.text);
          },
          icon: const Icon(Icons.send),
        ),
      ],
    );
  }
}

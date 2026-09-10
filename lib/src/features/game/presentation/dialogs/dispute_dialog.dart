import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';

/// Where a player says the result was not theirs to lose.
///
/// The one path off the forfeit card that is not "play another game": somebody
/// who lost a stake to their own network otherwise reads an exact breakdown of
/// what it cost them and has nowhere to go with it.
class DisputeDialog extends HookConsumerWidget {
  const DisputeDialog({super.key, required this._gameId});

  final String _gameId;

  static Future<void> show(BuildContext context, String gameId) =>
      showDialog<void>(
        context: context,
        builder: (_) => DisputeDialog(gameId: gameId),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.dispute;
    final reason = useTextEditingController();
    final isBusy = useState(false);
    final isFiled = useState(false);

    Future<void> send() async {
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      final text = reason.text.trim();

      if (text.isEmpty || isBusy.value) return;

      isBusy.value = true;

      try {
        await ref
            .read(fileDisputeUseCaseProvider)
            .call(gameId: _gameId, reason: text);

        isFiled.value = true;
        messenger.showSnackBar(SnackBar(content: Text(l10n.filed)));
        // The dialog owns this route, so this is the context to pop.
        navigator.pop();
      } on Object {
        messenger.showSnackBar(SnackBar(content: Text(l10n.failed)));
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return AlertDialog(
      backgroundColor: Palette.navy2,
      shape: RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      title: Text(l10n.title, style: AppText.h3),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        spacing: 14,
        children: [
          Text(
            l10n.body,
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
          TextField(
            controller: reason,
            maxLines: 4,
            maxLength: 500,
            decoration: InputDecoration(hintText: l10n.hint),
          ),
        ],
      ),
      actions: [
        GhostButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.t.common.cancel),
        ),
        GoldButton(
          onPressed: isBusy.value ? null : send,
          child: Text(l10n.send),
        ),
      ],
    );
  }
}

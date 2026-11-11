import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Asks before blocking [nickname], and answers whether to go ahead.
///
/// A block ends a friendship and cannot be seen by the other player, so it is
/// asked for rather than done on a slip of the finger in a menu. The question
/// says what a block closes and — because people expect otherwise — what it
/// does not: the two may still meet at a board.
Future<bool> showBlockPlayerDialog(
  BuildContext context, {
  required String nickname,
}) async {
  final isConfirmed = await showDialog<bool>(
    context: context,
    builder: (_) => _BlockPlayerDialog(nickname: nickname),
  );

  return isConfirmed ?? false;
}

class _BlockPlayerDialog extends StatelessWidget {
  const _BlockPlayerDialog({required this._nickname});

  final String _nickname;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile;

    return AlertDialog(
      backgroundColor: Palette.navy2,
      shape: RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      title: Text(t.block.title(nickname: _nickname), style: AppText.h3),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          spacing: 10,
          children: [
            Text(
              t.block.body,
              style: AppText.caption.copyWith(color: Palette.inkDim),
            ),
            Text(
              t.block.note,
              style: AppText.caption.copyWith(color: Palette.inkFaint),
            ),
          ],
        ),
      ),
      actions: [
        // The dialog owns this route, so its own context is the one to pop.
        GhostButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(t.actions.cancel),
        ),
        GoldButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(t.block.confirm),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Asks before finishing a tournament early, and answers whether to go ahead.
///
/// Finishing cannot be taken back — the score is frozen and the board takes no
/// more moves — so a slip of the finger on the rail must not do it. The
/// question names the score being locked in and when the fund is paid.
Future<bool> showFinishEarlyDialog(
  BuildContext context, {
  required int score,
}) async {
  final isConfirmed = await showDialog<bool>(
    context: context,
    builder: (_) => _FinishEarlyDialog(score: score),
  );

  return isConfirmed ?? false;
}

class _FinishEarlyDialog extends StatelessWidget {
  const _FinishEarlyDialog({required this._score});

  final int _score;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails.tournament;

    return AlertDialog(
      backgroundColor: Palette.navy2,
      shape: RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      title: Text(t.finishTitle, style: AppText.h3),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(
          t.finishBody(score: _score),
          style: AppText.caption.copyWith(color: Palette.inkDim),
        ),
      ),
      actions: [
        // The dialog owns this route, so its own context is the one to pop.
        GhostButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(t.finishCancel),
        ),
        GoldButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(t.finishConfirm),
        ),
      ],
    );
  }
}

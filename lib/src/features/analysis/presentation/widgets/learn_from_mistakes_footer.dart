import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/domain/mistake_drills.dart';
import 'package:playchess2earn/src/features/analysis/presentation/dialogs/learn_from_mistakes_dialog.dart';

/// The review card's footer (`flow.css` `.an-foot`): the gold "Learn from
/// mistakes", which replays the player's own [drills] (EG-869). The mockup's
/// "Openings" beside it is not built yet.
class LearnFromMistakesFooter extends StatelessWidget {
  const LearnFromMistakesFooter({super.key, required this._drills});

  final List<MistakeDrill> _drills;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: GoldButton(
        expand: true,
        padding: const EdgeInsets.all(10),
        onPressed: () => showLearnFromMistakesDialog(context, drills: _drills),
        child: Row(
          mainAxisSize: .min,
          spacing: 7,
          children: [
            const Icon(Icons.bolt_rounded, size: 15),
            Flexible(
              child: Text(context.t.analysis.learn.button, overflow: .ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

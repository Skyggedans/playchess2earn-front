import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';

/// "You left a session mid-way" → the one way back to it.
///
/// The server keeps a lock on a player's open table from the moment they enter
/// it, so a player who wandered back to the hub with a session still live
/// gets 409 on every other Play and, until now, had no path back short of the
/// address bar. The hub already knows the session's id; this hands it over.
///
/// The copy is neutral on purpose. The session may still be MATCHING — nobody
/// seated yet, no board to "return" to — or COUNTDOWN, or RUNNING with the
/// clock down; what is true in every case is that the stake is in escrow and
/// stays there until the session settles.
///
/// Sits first on the hub, above the hero: the stake is real money, and the
/// hero's "solve sharp" is a distraction from the money that is already down.
class PuzzleResumeStrip extends StatelessWidget {
  const PuzzleResumeStrip({super.key, required this._sessionId});

  final String _sessionId;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles;

    const badge = GlyphBadge(icon: Icons.play_circle_outline_rounded);

    final copy = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(t.resume.title, style: AppText.bodyBold),
        const SizedBox(height: 3),
        Text(t.resume.body, style: AppText.captionFaint),
      ],
    );

    final button = GoldButton(
      onPressed: () => PuzzleSessionRoute(_sessionId).go(context),
      child: Text(t.solve.resume),
    );

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      color: Palette.yellowFill08,
      // The phone frame has no room for two lines of copy beside a button; the
      // button takes a full row beneath, the way the free card's does.
      child: HubFrame.isPhone(context)
          ? Column(
              crossAxisAlignment: .stretch,
              children: [
                Row(
                  crossAxisAlignment: .start,
                  children: [
                    badge,
                    const SizedBox(width: 14),
                    Expanded(child: copy),
                  ],
                ),
                const SizedBox(height: 14),
                button,
              ],
            )
          : Row(
              children: [
                badge,
                const SizedBox(width: 14),
                Expanded(child: copy),
                const SizedBox(width: 14),
                button,
              ],
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_format.dart';

/// What replaces a money form while a timeout or a self-exclusion is in force.
///
/// The server already refuses both surfaces with a 423, so this is not the
/// authority — it is the difference between a form that quietly fails on submit
/// and one that says up front why it is closed. [RgLossTakeover] does the same
/// job for the softer case of a loss limit; a break outranks it, because a
/// limit pauses one window and a break closes the money side outright.
///
/// [onPlayCasual] and [onSolvePuzzles] are optional: neither counts toward a
/// limit and both stay open through a break, so they belong on the create-game
/// form — but offering "play a casual game" from inside a deposit dialog is a
/// non-sequitur, so that caller leaves them out.
class RgBreakTakeover extends StatelessWidget {
  const RgBreakTakeover({
    super.key,
    required this.kind,
    required this.endsAt,
    required this.onReviewBreak,
    this.onPlayCasual,
    this.onSolvePuzzles,
  });

  final ResponsibleBreakKind kind;

  /// When the break lifts, or null for one that never lifts on its own.
  final DateTime? endsAt;

  final VoidCallback onReviewBreak;
  final VoidCallback? onPlayCasual;
  final VoidCallback? onSolvePuzzles;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.blocked;
    final actions = context.t.responsible.createGame;
    final isTimeout = kind == .timeout;
    final ends = endsAt;

    // A self-exclusion that carries no end date never ends on its own, and
    // saying it "ends in —" would promise the opposite of what it is.
    final detail = switch ((isTimeout, ends)) {
      (true, final at?) => t.endsIn(
        left: rgTimeLeft(at.difference(DateTime.now())),
      ),
      (true, null) => '',
      (false, final at?) => t.selfExcludedUntil(date: rgDate(at)),
      (false, null) => t.selfExcludedPermanent,
    };

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Center(
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isTimeout ? Palette.cautionFill12 : Palette.redFill16,
              shape: .circle,
            ),
            child: Icon(
              isTimeout ? Icons.pause_rounded : Icons.shield_outlined,
              size: 22,
              color: isTimeout ? Palette.caution : Palette.red,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          isTimeout ? t.timeoutTitle : t.selfExcludedTitle,
          textAlign: .center,
          style: AppText.h3,
        ),
        const SizedBox(height: 8),
        Text(
          isTimeout ? t.timeout : t.selfExcluded,
          textAlign: .center,
          style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
        ),
        if (detail.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            detail,
            textAlign: .center,
            style: AppText.caption.copyWith(
              color: Palette.inkFaint,
              height: 1.5,
            ),
          ),
        ],
        if (onPlayCasual != null || onSolvePuzzles != null) ...[
          const SizedBox(height: 16),
          Wrap(
            alignment: .center,
            spacing: 10,
            runSpacing: 10,
            children: [
              ?switch (onPlayCasual) {
                final onPressed? => GoldButton(
                  onPressed: onPressed,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  child: Text(
                    actions.playCasual,
                    style: AppText.captionStrong.copyWith(
                      color: Palette.onPrimary,
                    ),
                  ),
                ),
                null => null,
              },
              ?switch (onSolvePuzzles) {
                final onPressed? => GhostButton(
                  onPressed: onPressed,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  child: Text(
                    actions.solvePuzzles,
                    style: AppText.captionStrong,
                  ),
                ),
                null => null,
              },
            ],
          ),
        ],
        const SizedBox(height: 12),
        Center(
          child: GestureDetector(
            onTap: onReviewBreak,
            child: Text(
              t.reviewBreak,
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
        ),
      ],
    );
  }
}

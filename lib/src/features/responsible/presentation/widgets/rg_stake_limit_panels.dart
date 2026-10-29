import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_format.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_usage_bar.dart';

/// Shown under the stake field once the amount is over the player's own cap
/// (mockup `.rg-stakecap`).
class RgStakeCapNotice extends StatelessWidget {
  const RgStakeCapNotice({
    super.key,
    required this.capUsd,
    required this.onUseCap,
    required this.onReviewLimits,
    this.setAt,
    this.isPlatform = false,
  });

  final double capUsd;

  /// When the player set their own cap, or null from a server that did not say
  /// — and never drawn for the platform's cap, which is not theirs to set.
  final DateTime? setAt;
  final VoidCallback onUseCap;
  final VoidCallback onReviewLimits;

  /// Whether the binding cap is the platform's, set by the account's reputation
  /// band, rather than one the player set for themselves.
  ///
  /// Changes the copy and drops the "Review limits" link: there is nothing to
  /// review, and sending somebody to a screen that cannot lift the cap they just
  /// hit is worse than saying plainly that it is not theirs to move.
  final bool isPlatform;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.createGame;

    return RgNoticeBox(
      icon: Icons.lock_outline_rounded,
      tone: .caution,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            isPlatform
                ? t.capNoticePlatform(cap: rgAmount(capUsd))
                : t.capNotice(cap: rgAmount(capUsd)),
            style: AppText.caption.copyWith(color: Palette.ink, height: 1.45),
          ),
          // Only for a cap of the player's own: the platform's is set by the
          // account's reputation band, and the line above it says so.
          if (!isPlatform && setAt != null) ...[
            const SizedBox(height: 4),
            Text(
              t.setOn(date: rgDate(setAt!)),
              style: AppText.caption.copyWith(
                color: Palette.inkFaint,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 8),
          // Wrapped, not a Row: the stake field sits in a narrow column on a
          // phone, and two buttons plus a link do not fit side by side there.
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: .center,
            children: [
              GhostButton(
                onPressed: onUseCap,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                child: Text(
                  t.stakeInstead(cap: rgAmount(capUsd)),
                  style: AppText.captionStrong,
                ),
              ),
              ?switch (isPlatform) {
                false => GestureDetector(
                  onTap: onReviewLimits,
                  child: Text(
                    t.reviewLimits,
                    style: AppText.captionStrong.copyWith(
                      color: Palette.yellow,
                    ),
                  ),
                ),
                true => null,
              },
            ],
          ),
        ],
      ),
    );
  }
}

/// What replaces the create-game form once the loss limit is reached (mockup
/// `.rg-lossover`).
///
/// Offers the two things still open rather than only refusing: the limit is on
/// money games, and casual chess and puzzles never counted toward it.
class RgLossTakeover extends StatelessWidget {
  const RgLossTakeover({
    super.key,
    required this.lostUsd,
    required this.resetsAt,
    required this.onPlayCasual,
    required this.onSolvePuzzles,
    required this.onReviewLimits,
  });

  final double lostUsd;
  final DateTime? resetsAt;
  final VoidCallback onPlayCasual;
  final VoidCallback onSolvePuzzles;
  final VoidCallback onReviewLimits;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.createGame;
    final left = resetsAt == null
        ? '—'
        : rgTimeLeft(resetsAt!.difference(DateTime.now()));

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Center(
          child: Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: Palette.cautionFill12,
              shape: .circle,
            ),
            child: const Icon(
              Icons.schedule_rounded,
              size: 22,
              color: Palette.caution,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(t.lossTitle, textAlign: .center, style: AppText.h3),
        const SizedBox(height: 8),
        Text(
          t.lossBody(amount: rgAmount(lostUsd), left: left),
          textAlign: .center,
          style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
        ),
        const SizedBox(height: 6),
        Text(
          t.lossNote,
          textAlign: .center,
          style: AppText.caption.copyWith(color: Palette.inkFaint, height: 1.5),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: .center,
          spacing: 10,
          runSpacing: 10,
          children: [
            GoldButton(
              onPressed: onPlayCasual,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Text(
                t.playCasual,
                style: AppText.captionStrong.copyWith(color: Palette.onPrimary),
              ),
            ),
            GhostButton(
              onPressed: onSolvePuzzles,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Text(t.solvePuzzles, style: AppText.captionStrong),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: GestureDetector(
            onTap: onReviewLimits,
            child: Text(
              t.reviewLimits,
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
        ),
      ],
    );
  }
}

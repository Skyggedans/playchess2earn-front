import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/consent_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/quiz_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/mission_labels.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// One mission on a player's card.
///
/// The right-hand slot is where the honesty lives. A mission whose budget ran
/// out says "ended" — **never a dead button**, which is what the design rules
/// out: a player who taps a Claim that cannot work learns nothing except that
/// the platform is broken.
class MissionRow extends StatelessWidget {
  const MissionRow({
    super.key,
    required this._claim,
    required this._onClaim,
    required this._isBusy,
  });

  final MissionClaim _claim;
  final VoidCallback _onClaim;
  final bool _isBusy;

  @override
  Widget build(BuildContext context) {
    final subtitle = missionCardSubtitle(
      context,
      _claim.template,
      threshold: _claim.threshold,
    );

    return Padding(
      key: E2eKeys.missionRow(_claim.missionId),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Pill(child: Text(missionCategoryLabel(context, _claim.category))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  missionCardTitle(
                    context,
                    _claim.template,
                    threshold: _claim.threshold,
                  ),
                  style: AppText.captionStrong,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppText.captionFaint),
                ],
                const SizedBox(height: 6),
                _Progress(claim: _claim),
                if (_claim.rewardCode != null) ...[
                  const SizedBox(height: 8),
                  _Code(code: _claim.rewardCode!),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: .end,
            mainAxisSize: .min,
            children: [
              // A code mission holds no money at all — its ceiling is the size
              // of the pool — so showing it as an amount would show zero.
              if (!_claim.rewardType.isCode)
                CoinAmount(
                  amount: formatSponsorMoney(_claim.rewardAmount),
                  size: 12,
                ),
              const SizedBox(height: 6),
              _Action(claim: _claim, onClaim: _onClaim, isBusy: _isBusy),
            ],
          ),
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.claim});

  final MissionClaim claim;

  @override
  Widget build(BuildContext context) {
    final done = (claim.progress / claim.threshold).clamp(0.0, 1.0);

    return ClipRRect(
      key: E2eKeys.missionProgress(claim.missionId),
      borderRadius: AppRadii.brSm,
      child: SizedBox(
        height: 5,
        // Stretched: a childless `ColoredBox` under a Row's loose constraints
        // collapses to zero height.
        child: Row(
          crossAxisAlignment: .stretch,
          children: [
            Expanded(
              flex: (done * 100).round().clamp(0, 100),
              child: const ColoredBox(color: Palette.yellow),
            ),
            Expanded(
              flex: 100 - (done * 100).round().clamp(0, 100),
              child: const ColoredBox(color: Palette.navy3),
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends ConsumerWidget {
  const _Action({
    required this.claim,
    required this.onClaim,
    required this.isBusy,
  });

  final MissionClaim claim;
  final VoidCallback onClaim;
  final bool isBusy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.missions;

    // Ended before anything else: a mission whose fund is gone is over, however
    // far this player got, and saying so beats a button that would fail. Not
    // for a reward already collected, though: the fund running dry afterwards
    // does not undo what the player was paid.
    if (claim.isExhausted &&
        claim.state != .claimable &&
        claim.state != .paid) {
      return Text(t.ended, style: AppText.captionFaint);
    }

    return switch (claim.state) {
      .paid => Text(
        t.claimed,
        key: E2eKeys.missionPaid(claim.missionId),
        style: AppText.caption.copyWith(color: Palette.green),
      ),
      .expired => Text(t.ended, style: AppText.captionFaint),
      .claimable => _Pulse(
        key: E2eKeys.missionClaim(claim.missionId),
        child: GoldButton(
          onPressed: isBusy ? null : onClaim,
          child: Text(t.claim),
        ),
      ),
      // The two missions whose progress is something the player does here
      // rather than something the server watches them do elsewhere. Both open
      // the door themselves; the reward is still collected by the Claim button
      // on the next pass, so nothing is paid without a deliberate second act.
      .active || .unknown when claim.needsQuiz => GhostButton(
        onPressed: isBusy
            ? null
            : () => showQuizDialog(context, missionId: claim.missionId),
        child: Text(t.takeQuiz),
      ),
      .active || .unknown when claim.needsConsent => GhostButton(
        onPressed: isBusy
            ? null
            : () => showConsentDialog(context, missionId: claim.missionId),
        child: Text(t.seeOffer),
      ),
      .active || .unknown => Text(
        t.progress(done: claim.progress, total: claim.threshold),
        style: AppText.captionFaint,
      ),
    };
  }
}

/// Draws the eye to a reward that is ready, without shouting.
///
/// Fades to 60% opacity and back over 1.2 s, and not at all when the
/// platform asks for less motion — the button is just as findable still.
class _Pulse extends HookWidget {
  const _Pulse({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isStill = MediaQuery.disableAnimationsOf(context);
    final controller = useAnimationController(
      duration: const Duration(milliseconds: 600),
    );

    final opacity = useMemoized(
      () => Tween<double>(begin: 1, end: 0.6).animate(controller),
      [controller],
    );

    useEffect(() {
      if (!isStill) controller.repeat(reverse: true);

      return controller.stop;
    }, [isStill]);

    if (isStill) return child;

    return FadeTransition(opacity: opacity, child: child);
  }
}

/// The code this player was handed, once it is theirs.
///
/// Shown in full rather than behind a reveal: it is already spent from the
/// pool and belongs to nobody else, and a code somebody cannot read is a code
/// they cannot use.
class _Code extends HookWidget {
  const _Code({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.missions.code;
    final isCopied = useState(false);

    return Row(
      children: [
        Text(t.title.toUpperCase(), style: AppText.label),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Palette.navy3,
              borderRadius: AppRadii.brSm,
            ),
            child: Text(
              code,
              style: AppText.captionStrong,
              overflow: .ellipsis,
            ),
          ),
        ),
        IconButton(
          tooltip: isCopied.value ? t.copied : t.copy,
          visualDensity: .compact,
          iconSize: 14,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: code));

            isCopied.value = true;
          },
          icon: Icon(
            isCopied.value ? Icons.check_rounded : Icons.copy_rounded,
            color: isCopied.value ? Palette.green : Palette.inkDim,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/application/referral_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/referral_format.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_card.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// The Referrals tab: your invite link and code, the invited → joined → active
/// funnel, the people you brought in, and — in the rail — the reward split,
/// accrual log and the monthly referrer leaderboard.
///
/// Own-profile only (the invite list is private), so it takes no [ProfileUser]:
/// everything it shows is the signed-in user's. Falls back to demo data when
/// [userId] is null, which is what a signed-out visitor to `/@me` sees.
class ReferralsTab extends ConsumerWidget {
  const ReferralsTab({super.key, required this.userId});

  final int? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (userId == null) {
      return _ReferralsView(summary: demoReferralSummary, isDemo: true);
    }

    return ref
        .watch(referralSummaryProvider)
        .when(
          data: (summary) => _ReferralsView(summary: summary, isDemo: false),
          loading: () => const _Status(child: PfSpinner()),
          error: (_, _) => _Status(
            child: Text(
              context.t.user.profile.referrals.cantLoad,
              style: AppText.bodyBold.copyWith(color: Palette.inkDim),
            ),
          ),
        );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Center(child: child),
    );
  }
}

class _ReferralsView extends StatelessWidget {
  const _ReferralsView({required this.summary, required this.isDemo});

  final ReferralSummary summary;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.isNarrowerThan(Breakpoints.laptop);

        final main = Column(
          crossAxisAlignment: .stretch,
          children: [
            _RefInviteHero(summary: summary),
            const SizedBox(height: 18),
            _RefHowItWorksCard(summary: summary),
            const SizedBox(height: 18),
            if (summary.joinedCount == 0)
              _RefEmptyCard(summary: summary)
            else ...[
              _RefFunnelCard(summary: summary),
              const SizedBox(height: 18),
              _RefInvitesCard(isDemo: isDemo),
            ],
          ],
        );

        final rail = Column(
          crossAxisAlignment: .stretch,
          children: [
            _RefRewardsCard(summary: summary),
            const SizedBox(height: 18),
            if (summary.joinedCount > 0) ...[
              _RefHistoryCard(isDemo: isDemo),
              const SizedBox(height: 18),
            ],
            _RefLeaderboardCard(summary: summary, isDemo: isDemo),
            const SizedBox(height: 18),
            const _RefTrustNote(),
          ],
        );

        if (isStacked) {
          return Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [main, const SizedBox(height: 18), rail],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(child: main),
              const SizedBox(width: 22),
              SizedBox(width: 320, child: rail),
            ],
          ),
        );
      },
    );
  }
}

// =====================================================
// INVITE HERO
// =====================================================

/// Copy-to-clipboard with a transient "Copied ✓". Returns the flag and the
/// copier; the flag falls back to false 1.6s after the last copy.
(bool, void Function(String)) _useCopied() {
  final isCopied = useState(false);

  final copy = useCallback((String text) {
    Clipboard.setData(ClipboardData(text: text));
    isCopied.value = true;
  }, const []);

  useEffect(() {
    if (!isCopied.value) return null;

    final timer = Future.delayed(const Duration(milliseconds: 1600), () {
      isCopied.value = false;
    });

    return timer.ignore;
  }, [isCopied.value]);

  return (isCopied.value, copy);
}

class _RefInviteHero extends HookWidget {
  const _RefInviteHero({required this.summary});

  final ReferralSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;
    final (isLinkCopied, copyLink) = _useCopied();

    final main = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(
          t.heroKicker.toUpperCase(),
          style: AppText.label.copyWith(
            fontSize: 11,
            letterSpacing: 1.54,
            color: Palette.onPrimary.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 9),
        Text(
          t.heroTitle,
          style: AppText.h2.copyWith(fontSize: 26, color: Palette.onPrimary),
        ),
        const SizedBox(height: 11),
        _HeroBlurb(amount: summary.referrerReward),
        const SizedBox(height: 18),
        _RefCodeChip(code: summary.code),
        const SizedBox(height: 11),
        _RefLinkRow(
          link: summary.link,
          isCopied: isLinkCopied,
          onCopy: () => copyLink(summary.link),
        ),
        const SizedBox(height: 16),
        _RefShareRow(link: summary.link),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 26),
      decoration: const BoxDecoration(
        gradient: amberDiagonalGradient,
        borderRadius: AppRadii.brLg,
        boxShadow: primaryShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The QR sits beside the copy until the panel is too narrow to hold
          // both, then goes rather than shrinks — a 132px code that no longer
          // scans is worse than none (the mockup drops it at 620px too).
          if (constraints.isNarrowerThan(Breakpoints.smallPhone)) {
            return main;
          }

          return Row(
            crossAxisAlignment: .center,
            children: [
              Expanded(child: main),
              const SizedBox(width: 26),
              _RefQrTile(link: summary.link),
            ],
          );
        },
      ),
    );
  }
}

/// The hero blurb, with the reward amount inlined as a coin + figure.
class _HeroBlurb extends StatelessWidget {
  const _HeroBlurb({required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    final body = AppText.body.copyWith(
      fontSize: 14.5,
      height: 1.55,
      color: Palette.onPrimary.withValues(alpha: 0.9),
    );

    final (before, after) = splitAroundAmount(
      context.t.user.profile.referrals.heroBody(amount: amountSlot),
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: before),
            WidgetSpan(
              alignment: .middle,
              child: CoinAmount(
                amount: formatReferralMoney(amount),
                size: 14,
                color: Palette.onPrimary,
                style: body,
              ),
            ),
            TextSpan(text: after),
          ],
        ),
        style: body,
      ),
    );
  }
}

class _RefCodeChip extends HookWidget {
  const _RefCodeChip({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;
    final (isCopied, copy) = _useCopied();

    return Align(
      alignment: .centerLeft,
      child: Tooltip(
        message: t.copyYourCode,
        child: InkWell(
          onTap: () => copy(code),
          borderRadius: BorderRadius.circular(13),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 11, 13, 11),
            decoration: BoxDecoration(
              color: Palette.onPrimary.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(13),
            ),
            // Scales down rather than ellipsises on a narrow screen: half a
            // referral code is not a referral code.
            child: FittedBox(
              fit: .scaleDown,
              alignment: .centerLeft,
              child: Row(
                mainAxisSize: .min,
                children: [
                  Text(
                    t.yourCode.toUpperCase(),
                    style: AppText.label.copyWith(
                      fontSize: 10,
                      letterSpacing: 1,
                      color: Palette.yellowSoft.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    code,
                    style: AppText.display.copyWith(
                      fontSize: 21,
                      letterSpacing: 0.63,
                      color: Palette.yellowSoft,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      color: Palette.yellowFill16,
                      borderRadius: BorderRadius.all(Radius.circular(999)),
                    ),
                    child: Text(
                      isCopied ? t.copied : t.copy,
                      style: AppText.captionStrong.copyWith(
                        fontSize: 11.5,
                        color: Palette.yellow,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RefLinkRow extends StatelessWidget {
  const _RefLinkRow({
    required this.link,
    required this.isCopied,
    required this.onCopy,
  });

  final String link;
  final bool isCopied;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: .centerLeft,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.34),
                borderRadius: BorderRadius.circular(11),
              ),
              child: _LinkText(link: link),
            ),
          ),
          const SizedBox(width: 9),
          _DarkButton(
            label: isCopied ? t.linkCopied : t.copyLink,
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}

/// The link with its scheme dimmed — the part nobody needs to read.
class _LinkText extends StatelessWidget {
  const _LinkText({required this.link});

  final String link;

  @override
  Widget build(BuildContext context) {
    final base = AppText.bodyBold.copyWith(
      fontSize: 14,
      color: Palette.onPrimary,
    );

    final (scheme, rest) = splitScheme(link);

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: scheme,
            style: base.copyWith(
              color: Palette.onPrimary.withValues(alpha: 0.5),
            ),
          ),
          TextSpan(text: rest),
        ],
      ),
      style: base,
      maxLines: 1,
      overflow: .ellipsis,
    );
  }
}

/// The hero's dark-on-amber button — the amber panel inverts the usual gold CTA.
class _DarkButton extends StatelessWidget {
  const _DarkButton({
    required this.label,
    required this.onPressed,
    this.isExpanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Palette.onPrimary.withValues(alpha: 0.9),
        foregroundColor: Palette.yellowSoft,
        disabledBackgroundColor: Palette.onPrimary.withValues(alpha: 0.45),
        disabledForegroundColor: Palette.yellowSoft.withValues(alpha: 0.5),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        textStyle: AppText.bodyBold.copyWith(fontSize: 14),
      ),
      child: Text(label),
    );

    return isExpanded
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}

class _RefShareRow extends StatelessWidget {
  const _RefShareRow({required this.link});

  final String link;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;
    final message = '${t.shareMessage} $link';

    // The mockup's chips only copy the link; these actually open the channel —
    // four buttons wearing network names that silently copied would be a small
    // lie told four times.
    final channels = [
      (
        t.shareTelegram,
        'https://t.me/share/url?url=${Uri.encodeComponent(link)}'
            '&text=${Uri.encodeComponent(t.shareMessage)}',
      ),
      (t.shareWhatsApp, 'https://wa.me/?text=${Uri.encodeComponent(message)}'),
      (
        t.shareX,
        'https://twitter.com/intent/tweet?url=${Uri.encodeComponent(link)}'
            '&text=${Uri.encodeComponent(t.shareMessage)}',
      ),
      (
        t.shareEmail,
        'mailto:?subject=${Uri.encodeComponent(t.shareSubject)}'
            '&body=${Uri.encodeComponent(message)}',
      ),
    ];

    return Row(
      crossAxisAlignment: .center,
      children: [
        Text(
          t.shareVia.toUpperCase(),
          style: AppText.label.copyWith(
            fontSize: 11,
            letterSpacing: 1.1,
            color: Palette.onPrimary.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final (label, url) in channels)
                _ShareChip(label: label, url: url),
            ],
          ),
        ),
      ],
    );
  }
}

class _ShareChip extends StatelessWidget {
  const _ShareChip({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => launchUrl(Uri.parse(url), mode: .externalApplication),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.32),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: AppText.bodyBold.copyWith(
            fontSize: 13,
            color: Palette.onPrimary,
          ),
        ),
      ),
    );
  }
}

/// A real, scannable QR — the mockup's tile is a striped placeholder, but a
/// decorative square captioned "scan to join" that does not scan is a worse
/// thing to ship than no square at all.
class _RefQrTile extends StatelessWidget {
  const _RefQrTile({required this.link});

  final String link;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    return Column(
      mainAxisSize: .min,
      children: [
        Container(
          width: 132,
          height: 132,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Palette.onPrimary.withValues(alpha: 0.18),
            ),
          ),
          child: QrImageView(
            data: link,
            version: QrVersions.auto,
            padding: EdgeInsets.zero,
            backgroundColor: Colors.transparent,
            eyeStyle: const QrEyeStyle(
              eyeShape: .square,
              color: Palette.onPrimary,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: .square,
              color: Palette.onPrimary,
            ),
          ),
        ),
        const SizedBox(height: 9),
        Text(
          t.scanToJoin.toUpperCase(),
          style: AppText.label.copyWith(
            fontSize: 11,
            letterSpacing: 0.88,
            color: Palette.onPrimary.withValues(alpha: 0.62),
          ),
        ),
      ],
    );
  }
}

// =====================================================
// HOW IT WORKS
// =====================================================

class _RefHowItWorksCard extends StatelessWidget {
  const _RefHowItWorksCard({required this.summary});

  final ReferralSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    return PfCard(
      title: t.howTitle,
      isPadded: false,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _RefStepsGrid(reward: summary.referrerReward),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Palette.line)),
            ),
            child: Text(
              t.fine,
              style: AppText.caption.copyWith(
                fontSize: 12.5,
                height: 1.55,
                color: Palette.inkFaint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RefStepsGrid extends StatelessWidget {
  const _RefStepsGrid({required this.reward});

  final double reward;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    final steps = [
      (n: '1', title: t.step1Title, body: t.step1Body, hasAmount: false),
      (n: '2', title: t.step2Title, body: t.step2Body, hasAmount: false),
      (
        n: '3',
        title: t.step3Title,
        body: t.step3Body(amount: amountSlot),
        hasAmount: true,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // The mockup's 720px media query is on the viewport; this measures the
        // column, which the rail has already narrowed — so the threshold is
        // what three cards actually need, not what the window has.
        if (constraints.isNarrowerThan(Breakpoints.smallPhone)) {
          return Column(
            crossAxisAlignment: .stretch,
            children: [
              for (final (i, step) in steps.indexed) ...[
                if (i > 0)
                  const SizedBox(
                    height: 1,
                    child: ColoredBox(color: Palette.line),
                  ),
                _RefStep(
                  number: step.n,
                  title: step.title,
                  body: step.body,
                  reward: step.hasAmount ? reward : null,
                ),
              ],
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              for (final (i, step) in steps.indexed) ...[
                if (i > 0)
                  const SizedBox(
                    width: 1,
                    child: ColoredBox(color: Palette.line),
                  ),
                Expanded(
                  child: _RefStep(
                    number: step.n,
                    title: step.title,
                    body: step.body,
                    reward: step.hasAmount ? reward : null,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _RefStep extends StatelessWidget {
  const _RefStep({
    required this.number,
    required this.title,
    required this.body,
    this.reward,
  });

  final String number;
  final String title;
  final String body;

  /// When set, the amount is inlined into [body] at its `{amount}` slot.
  final double? reward;

  @override
  Widget build(BuildContext context) {
    final bodyStyle = AppText.bodyDim.copyWith(fontSize: 13, height: 1.5);

    return Container(
      color: Palette.navy2,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: .center,
            decoration: const BoxDecoration(
              color: Palette.yellowFill16,
              borderRadius: BorderRadius.all(Radius.circular(9)),
            ),
            child: Text(
              number,
              style: AppText.display.copyWith(
                fontSize: 16,
                color: Palette.yellow,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(title, style: AppText.bodyBold.copyWith(fontSize: 15)),
          const SizedBox(height: 6),
          if (reward == null)
            Text(body, style: bodyStyle)
          else
            _StepBodyWithAmount(body: body, reward: reward!, style: bodyStyle),
        ],
      ),
    );
  }
}

class _StepBodyWithAmount extends StatelessWidget {
  const _StepBodyWithAmount({
    required this.body,
    required this.reward,
    required this.style,
  });

  final String body;
  final double reward;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final (before, after) = splitAroundAmount(body);

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: before),
          WidgetSpan(
            alignment: .middle,
            child: CoinAmount(
              amount: formatReferralMoney(reward),
              size: 12.5,
              color: Palette.yellow,
              style: style.copyWith(color: Palette.ink),
            ),
          ),
          TextSpan(text: after),
        ],
      ),
      style: style,
    );
  }
}

// =====================================================
// FUNNEL
// =====================================================

class _RefFunnelCard extends StatelessWidget {
  const _RefFunnelCard({required this.summary});

  final ReferralSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    final stages = [
      (
        label: t.funnelInvited,
        sub: t.funnelInvitedSub,
        n: summary.invitedCount,
        color: Palette.inkDim,
      ),
      (
        label: t.funnelJoined,
        sub: t.funnelJoinedSub,
        n: summary.joinedCount,
        color: Palette.blue,
      ),
      (
        label: t.funnelActive,
        sub: t.funnelActiveSub,
        n: summary.activeCount,
        color: Palette.green,
      ),
    ];

    final top = stages.first.n;

    return PfCard(
      title: t.funnelTitle,
      isPadded: false,
      action: Text(
        t.funnelReach(pct: percentOf(summary.activeCount, top)),
        style: AppText.statusLabel.copyWith(fontSize: 13),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            for (final (i, stage) in stages.indexed) ...[
              if (i > 0) const SizedBox(height: 20),
              _RefFunnelStage(
                label: stage.label,
                sub: stage.sub,
                count: stage.n,
                color: stage.color,
                fraction: top == 0 ? 0 : stage.n / top,
                conversion: i == 0
                    ? null
                    : t.funnelConversion(
                        pct: percentOf(stage.n, stages[i - 1].n),
                        stage: stages[i - 1].label.toLowerCase(),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RefFunnelStage extends StatelessWidget {
  const _RefFunnelStage({
    required this.label,
    required this.sub,
    required this.count,
    required this.color,
    required this.fraction,
    required this.conversion,
  });

  final String label;
  final String sub;
  final int count;
  final Color color;
  final double fraction;
  final String? conversion;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          crossAxisAlignment: .baseline,
          textBaseline: .alphabetic,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: .circle),
            ),
            const SizedBox(width: 8),
            Text(label, style: AppText.bodyBold.copyWith(fontSize: 14.5)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                sub,
                style: AppText.caption.copyWith(
                  fontSize: 12.5,
                  color: Palette.inkFaint,
                ),
                maxLines: 1,
                overflow: .ellipsis,
              ),
            ),
            const SizedBox(width: 10),
            Text('$count', style: AppText.display.copyWith(fontSize: 22)),
          ],
        ),
        const SizedBox(height: 8),
        _RefFunnelTrack(fraction: fraction, color: color),
        if (conversion != null) ...[
          const SizedBox(height: 7),
          Align(
            alignment: .centerLeft,
            child: Text(
              conversion!,
              style: AppText.captionStrong.copyWith(
                fontSize: 12,
                color: Palette.inkFaint,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _RefFunnelTrack extends StatelessWidget {
  const _RefFunnelTrack({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: Container(
        height: 12,
        color: Palette.navy1,
        child: Align(
          alignment: .centerLeft,
          child: FractionallySizedBox(
            widthFactor: fraction.clamp(0.0, 1.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================
// INVITES LIST
// =====================================================

class _RefInvitesCard extends ConsumerWidget {
  const _RefInvitesCard({required this.isDemo});

  final bool isDemo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.referrals;

    if (isDemo) {
      return _RefInvitesList(invites: demoReferralInvites);
    }

    return ref
        .watch(referralInvitesProvider)
        .when(
          data: (invites) => _RefInvitesList(invites: invites),
          loading: () =>
              _invitesCard(context, count: null, child: const PfCardSpinner()),
          error: (_, _) => _invitesCard(
            context,
            count: null,
            child: PfMuted(t.invitesCantLoad),
          ),
        );
  }
}

/// The invites card shell — a rich title (label + count) with the privacy note
/// as its action.
PfCard _invitesCard(
  BuildContext context, {
  required int? count,
  required Widget child,
}) {
  final t = context.t.user.profile.referrals;

  return PfCard(
    isPadded: false,
    titleWidget: Row(
      mainAxisSize: .min,
      children: [
        // The count must never be the thing that drops, so the label yields
        // first — a clipped title still reads, a missing number misleads.
        Flexible(
          child: Text(
            t.invitesTitle,
            style: AppText.h3.copyWith(fontSize: 17),
            maxLines: 1,
            overflow: .ellipsis,
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 6),
          Text(
            '$count',
            style: AppText.bodyBold.copyWith(
              fontSize: 13,
              color: Palette.inkDim,
            ),
          ),
        ],
      ],
    ),
    // Bounded because PfCard lays its action out unbounded: this note is far
    // wordier than the links and counts that slot normally holds, and left to
    // its natural width it takes the header and leaves the title ~50px.
    action: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 170),
      child: Text(
        t.invitesPrivate,
        textAlign: .end,
        style: AppText.captionStrong.copyWith(
          fontSize: 12,
          color: Palette.inkDim,
        ),
      ),
    ),
    child: child,
  );
}

class _RefInvitesList extends StatelessWidget {
  const _RefInvitesList({required this.invites});

  final List<ReferralInvite> invites;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    if (invites.isEmpty) {
      return _invitesCard(context, count: 0, child: PfMuted(t.invitesEmpty));
    }

    return _invitesCard(
      context,
      count: invites.length,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (i, invite) in invites.indexed)
            _RefInviteRow(invite: invite, isLast: i == invites.length - 1),
        ],
      ),
    );
  }
}

class _RefInviteRow extends StatelessWidget {
  const _RefInviteRow({required this.invite, required this.isLast});

  final ReferralInvite invite;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    final note = switch (invite.status) {
      .active => t.noteActive,
      .joined => t.noteJoined,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Below the mockup's 600px the joined date and reward drop; the
          // nickname and its status are what the row is for.
          final isNarrow = constraints.isNarrowerThan(Breakpoints.tinyPhone);

          return Row(
            children: [
              TileAvatar(name: invite.nickname, size: 36),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Text(
                      invite.nickname,
                      style: AppText.bodyBold.copyWith(fontSize: 14),
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      note,
                      style: AppText.bodyDim.copyWith(fontSize: 12),
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                  ],
                ),
              ),
              if (!isNarrow) ...[
                const SizedBox(width: 14),
                SizedBox(
                  width: 92,
                  child: Text(
                    t.joinedOn(date: formatInviteDate(invite.joinedAt)),
                    style: AppText.captionStrong.copyWith(
                      fontSize: 12.5,
                      color: Palette.inkDim,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 14),
              _RefStatusPill(status: invite.status),
              if (!isNarrow) ...[
                const SizedBox(width: 14),
                SizedBox(
                  width: 64,
                  child: Align(
                    alignment: .centerRight,
                    child: invite.reward == null
                        ? Text(
                            '—',
                            style: AppText.bodyBold.copyWith(
                              fontSize: 14,
                              color: Palette.inkDim,
                            ),
                          )
                        : CoinAmount(
                            amount: formatReferralMoney(invite.reward!),
                            size: 12,
                            color: Palette.yellow,
                          ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RefStatusPill extends StatelessWidget {
  const _RefStatusPill({required this.status});

  final ReferralStatus status;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    final (label, color, background) = switch (status) {
      .active => (t.statusActive, Palette.green, Palette.greenFill16),
      .joined => (t.statusJoined, Palette.blueBright, Palette.blueFill16),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        // The border tints with the pill rather than taking a token of its own —
        // it exists only to lift the fill off the card.
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: .circle),
          ),
          const SizedBox(width: 7),
          Text(label, style: AppText.pill.copyWith(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}

// =====================================================
// REWARDS (rail)
// =====================================================

class _RefRewardsCard extends StatelessWidget {
  const _RefRewardsCard({required this.summary});

  final ReferralSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: const BoxDecoration(
        gradient: amberDiagonalGradient,
        borderRadius: AppRadii.brLg,
        boxShadow: primaryShadow,
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(
            t.rewardsAvailable.toUpperCase(),
            style: AppText.label.copyWith(
              fontSize: 11,
              letterSpacing: 1.1,
              color: Palette.onPrimary.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 6),
          CoinAmount(
            amount: formatReferralMoneyExact(summary.available),
            size: 26,
            color: Palette.onPrimary,
            style: AppText.display.copyWith(
              fontSize: 34,
              height: 1,
              color: Palette.onPrimary,
            ),
          ),
          const SizedBox(height: 16),
          _RefRewardSplit(
            clearing: summary.clearing,
            earnedTotal: summary.earnedTotal,
          ),
          const SizedBox(height: 16),
          // `available` is the sum of rewards ReferralPayoutService has ALREADY
          // credited into the wallet, so there is nothing here to withdraw from
          // — the money is in the balance, and the honest CTA points at it.
          // (The old copy dated from when MoneyService really was a stub.)
          _DarkButton(
            label: summary.available > 0 ? t.openBalance : t.nothingToWithdraw,
            onPressed: summary.available > 0
                ? () => const MyProfileTabRoute('balance').go(context)
                : null,
            isExpanded: true,
          ),
          const SizedBox(height: 11),
          Text(
            t.rewardsNote,
            style: AppText.caption.copyWith(
              fontSize: 11.5,
              height: 1.5,
              color: Palette.onPrimary.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }
}

class _RefRewardSplit extends StatelessWidget {
  const _RefRewardSplit({required this.clearing, required this.earnedTotal});

  final double clearing;
  final double earnedTotal;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: Palette.onPrimary.withValues(alpha: 0.16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              Expanded(
                child: _RefSplitCell(
                  label: t.rewardsClearing,
                  amount: clearing,
                ),
              ),
              const SizedBox(width: 1),
              Expanded(
                child: _RefSplitCell(
                  label: t.rewardsEarnedTotal,
                  amount: earnedTotal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RefSplitCell extends StatelessWidget {
  const _RefSplitCell({required this.label, required this.amount});

  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white.withValues(alpha: 0.26),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(
            label.toUpperCase(),
            style: AppText.label.copyWith(
              fontSize: 10.5,
              letterSpacing: 0.63,
              color: Palette.onPrimary.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 5),
          CoinAmount(
            amount: formatReferralMoneyExact(amount),
            size: 12,
            color: Palette.onPrimary,
            style: AppText.bodyBold.copyWith(
              fontSize: 15,
              color: Palette.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// REWARD HISTORY (rail)
// =====================================================

class _RefHistoryCard extends ConsumerWidget {
  const _RefHistoryCard({required this.isDemo});

  final bool isDemo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.referrals;

    if (isDemo) {
      return _RefHistoryList(entries: demoReferralHistory);
    }

    return ref
        .watch(referralHistoryProvider)
        .when(
          data: (entries) => _RefHistoryList(entries: entries),
          loading: () =>
              PfCard(title: t.historyTitle, child: const PfCardSpinner()),
          error: (_, _) =>
              PfCard(title: t.historyTitle, child: PfMuted(t.historyCantLoad)),
        );
  }
}

class _RefHistoryList extends StatelessWidget {
  const _RefHistoryList({required this.entries});

  final List<ReferralHistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    if (entries.isEmpty) {
      return PfCard(title: t.historyTitle, child: PfMuted(t.historyEmpty));
    }

    return PfCard(
      title: t.historyTitle,
      isPadded: false,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (i, entry) in entries.indexed)
            _RefHistoryRow(entry: entry, isLast: i == entries.length - 1),
        ],
      ),
    );
  }
}

class _RefHistoryRow extends StatelessWidget {
  const _RefHistoryRow({required this.entry, required this.isLast});

  final ReferralHistoryEntry entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;
    final isClearing = entry.state == .clearing;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          TileAvatar(name: entry.nickname, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  t.historyFirstPaidGame,
                  style: AppText.bodyStrong.copyWith(fontSize: 13),
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.nickname} · ${formatInviteDate(entry.at)}',
                  style: AppText.bodyDim.copyWith(fontSize: 11.5),
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: .end,
            mainAxisSize: .min,
            children: [
              Text(
                formatAccrual(entry.amount),
                style: AppText.bodyBold.copyWith(
                  fontSize: 14,
                  color: isClearing ? Palette.inkDim : Palette.green,
                ),
              ),
              if (isClearing) ...[
                const SizedBox(height: 2),
                Text(
                  t.historyClearing.toUpperCase(),
                  style: AppText.label.copyWith(
                    fontSize: 10,
                    letterSpacing: 0.4,
                    color: Palette.inkFaint,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// =====================================================
// LEADERBOARD (rail)
// =====================================================

class _RefLeaderboardCard extends ConsumerWidget {
  const _RefLeaderboardCard({required this.summary, required this.isDemo});

  final ReferralSummary summary;
  final bool isDemo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.referrals;

    // Opting out is a client-side fact — no need to fetch a ranking the user
    // has already said they don't want to be in.
    if (summary.leaderboardPrivacy == .hidden) {
      return _RefLeaderboardOptIn(isDemo: isDemo);
    }

    if (isDemo) {
      return _RefLeaderboardList(
        leaderboard: demoReferralLeaderboard,
        isDemo: true,
      );
    }

    return ref
        .watch(referralLeaderboardProvider)
        .when(
          data: (leaderboard) =>
              _RefLeaderboardList(leaderboard: leaderboard, isDemo: false),
          loading: () =>
              PfCard(title: t.leaderboardTitle, child: const PfCardSpinner()),
          error: (_, _) => PfCard(
            title: t.leaderboardTitle,
            child: PfMuted(t.leaderboardCantLoad),
          ),
        );
  }
}

/// Shown when the user is off the leaderboard. Joining lands on `anon` — the
/// copy promises the username appears only if you choose to show it, and that
/// choice is the footer toggle, not this button.
class _RefLeaderboardOptIn extends ConsumerWidget {
  const _RefLeaderboardOptIn({required this.isDemo});

  final bool isDemo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.referrals;

    return PfCard(
      title: t.leaderboardTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(
            t.leaderboardOffBody,
            style: AppText.bodyDim.copyWith(fontSize: 13.5, height: 1.55),
          ),
          const SizedBox(height: 14),
          GhostButton(
            onPressed: isDemo
                ? null
                : () => ref
                      .read(referralActionsProvider.notifier)
                      .setPrivacy(.anon),
            expand: true,
            child: Text(t.leaderboardJoin),
          ),
        ],
      ),
    );
  }
}

class _RefLeaderboardList extends ConsumerWidget {
  const _RefLeaderboardList({required this.leaderboard, required this.isDemo});

  final ReferralLeaderboard leaderboard;
  final bool isDemo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.referrals;
    final isAnon = leaderboard.privacy == .anon;

    // Your own row is appended when you rank below the cut, so the list can
    // show you without paging to you.
    final rows = [...leaderboard.entries, ?leaderboard.me];

    if (rows.isEmpty) {
      return PfCard(
        title: t.leaderboardTitle,
        child: PfMuted(t.leaderboardEmpty),
      );
    }

    return PfCard(
      title: t.leaderboardTitle,
      isPadded: false,
      action: Text(
        t.leaderboardMonth,
        style: AppText.captionStrong.copyWith(
          fontSize: 12.5,
          color: Palette.inkDim,
        ),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final entry in rows) _RefLeaderboardRow(entry: entry),
          _RefLeaderboardFooter(isAnon: isAnon, isDemo: isDemo),
        ],
      ),
    );
  }
}

class _RefLeaderboardRow extends StatelessWidget {
  const _RefLeaderboardRow({required this.entry});

  final ReferralLeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;
    final name = entry.nickname;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
      decoration: BoxDecoration(
        color: entry.isMe ? Palette.yellowFill08 : null,
        border: const Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              '${entry.rank}',
              textAlign: .center,
              style: AppText.display.copyWith(
                fontSize: 15,
                color: entry.isMe ? Palette.yellow : Palette.inkDim,
              ),
            ),
          ),
          const SizedBox(width: 11),
          // An anonymised row has no name to hash an avatar from — a glyph is
          // the honest stand-in.
          if (name == null)
            const _RefAnonAvatar()
          else
            TileAvatar(name: name, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Row(
                  mainAxisSize: .min,
                  children: [
                    Flexible(
                      child: Text(
                        name ?? t.leaderboardAnonName,
                        style: AppText.bodyBold.copyWith(fontSize: 13.5),
                        maxLines: 1,
                        overflow: .ellipsis,
                      ),
                    ),
                    if (entry.isMe) ...[
                      const SizedBox(width: 7),
                      const _RefYouBadge(),
                    ],
                  ],
                ),
                if (entry.region != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    entry.region!,
                    style: AppText.caption.copyWith(
                      fontSize: 11,
                      color: Palette.inkFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 11),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${entry.activeCount} '),
                TextSpan(
                  text: t.leaderboardActive,
                  style: AppText.captionStrong.copyWith(
                    fontSize: 11,
                    color: Palette.inkFaint,
                  ),
                ),
              ],
            ),
            style: AppText.bodyBold.copyWith(
              fontSize: 13,
              color: Palette.inkDim,
            ),
          ),
          const SizedBox(width: 11),
          CoinAmount(
            amount: formatReferralMoney(entry.earned),
            size: 12,
            color: Palette.yellow,
          ),
        ],
      ),
    );
  }
}

class _RefAnonAvatar extends StatelessWidget {
  const _RefAnonAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: .center,
      decoration: const BoxDecoration(
        color: Palette.navy3,
        borderRadius: BorderRadius.all(Radius.circular(9)),
      ),
      child: Text(
        '?',
        style: AppText.bodyBold.copyWith(color: Palette.inkFaint),
      ),
    );
  }
}

class _RefYouBadge extends StatelessWidget {
  const _RefYouBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: const BoxDecoration(
        color: Palette.yellowFill16,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        context.t.user.profile.referrals.leaderboardYou.toUpperCase(),
        style: AppText.label.copyWith(
          fontSize: 9.5,
          letterSpacing: 0.57,
          color: Palette.yellow,
        ),
      ),
    );
  }
}

/// The name toggle: anon ⇄ opted. Leaving the board entirely is not offered
/// here — the mockup's footer only flips the name.
class _RefLeaderboardFooter extends ConsumerWidget {
  const _RefLeaderboardFooter({required this.isAnon, required this.isDemo});

  final bool isAnon;
  final bool isDemo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.referrals;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              isAnon ? t.leaderboardAnonFoot : t.leaderboardNamedFoot,
              style: AppText.bodyDim.copyWith(fontSize: 12.5),
            ),
          ),
          const SizedBox(width: 8),
          PfCardLink(
            label: isAnon ? t.leaderboardShowName : t.leaderboardGoAnon,
            onTap: isDemo
                ? () {}
                : () => ref
                      .read(referralActionsProvider.notifier)
                      .setPrivacy(isAnon ? .opted : .anon),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// TRUST NOTE (rail)
// =====================================================

class _RefTrustNote extends StatelessWidget {
  const _RefTrustNote();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;
    final body = AppText.bodyDim.copyWith(fontSize: 12.5, height: 1.55);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: .center,
            decoration: BoxDecoration(
              color: Palette.green.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.shield_outlined,
              size: 16,
              color: Palette.green,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${t.trustLead} ',
                    style: body.copyWith(color: Palette.ink),
                  ),
                  TextSpan(text: t.trustBody),
                ],
              ),
              style: body,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// EMPTY STATE
// =====================================================

class _RefEmptyCard extends HookWidget {
  const _RefEmptyCard({required this.summary});

  final ReferralSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;
    final (isCopied, copy) = _useCopied();

    return PfCard(
      isPadded: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 42, 28, 36),
            child: Column(
              mainAxisSize: .min,
              children: [
                PieceMark(
                  role: .pawn,
                  size: 46,
                  color: Palette.yellow.withValues(alpha: 0.9),
                ),
                const SizedBox(height: 12),
                Text(
                  t.emptyTitle,
                  textAlign: .center,
                  style: AppText.h3.copyWith(fontSize: 21),
                ),
                const SizedBox(height: 12),
                Text(
                  t.emptyBody,
                  textAlign: .center,
                  style: AppText.bodyDim.copyWith(fontSize: 14, height: 1.6),
                ),
                const SizedBox(height: 22),
                _RefEmptyLinkRow(
                  link: summary.link,
                  isCopied: isCopied,
                  onCopy: () => copy(summary.link),
                ),
                const SizedBox(height: 16),
                Text(
                  t.emptyStep.toUpperCase(),
                  style: AppText.label.copyWith(
                    fontSize: 11.5,
                    letterSpacing: 0.69,
                    color: Palette.inkFaint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RefEmptyLinkRow extends StatelessWidget {
  const _RefEmptyLinkRow({
    required this.link,
    required this.isCopied,
    required this.onCopy,
  });

  final String link;
  final bool isCopied;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.referrals;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: .centerLeft,
              decoration: BoxDecoration(
                color: Palette.navy1,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: Palette.line),
              ),
              child: Text(
                link,
                style: AppText.bodyBold.copyWith(
                  fontSize: 13.5,
                  color: Palette.inkDim,
                ),
                maxLines: 1,
                overflow: .ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 9),
          GoldButton(
            onPressed: onCopy,
            child: Text(isCopied ? t.emptyCopied : t.emptyCopy),
          ),
        ],
      ),
    );
  }
}

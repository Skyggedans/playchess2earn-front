import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/support_contact.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_provider.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_withdrawal_context.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_allowance.dart';
import 'package:playchess2earn/src/features/kyc/presentation/widgets/kyc_document_row.dart';
import 'package:playchess2earn/src/features/kyc/presentation/widgets/kyc_document_tile.dart';
import 'package:playchess2earn/src/features/responsible/integration/widgets.dart';
import 'package:playchess2earn/src/features/wallet/integration/formatting.dart';
import 'package:url_launcher/url_launcher.dart';

/// How often a page with an open review asks again. A person is deciding, and
/// nothing pushes that.
const _pollInterval = Duration(seconds: 20);

/// Narrower than Settings: this is a form with two tiles, not a dashboard.
const double _pageMaxWidth = 720;

/// Identity verification: one screen, four states.
///
/// Reached both from Settings and from the withdrawal form, which is why it is
/// a route rather than a step inside the form: a decision arrives hours later
/// and its notification has to have somewhere to land.
class KycVerificationPage extends HookConsumerWidget {
  const KycVerificationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kyc;
    final standingAsync = ref.watch(kycStandingProvider);
    final standing = standingAsync.asData?.value;

    useInterval(() {
      if (standing?.status != KycStatus.inReview) return;

      ref.invalidate(kycStandingProvider);
    }, _pollInterval);

    // No Scaffold and no AppBar: this is a page inside the shell, which draws
    // the header already. One that brought its own would hang a second title
    // under the first, which is what every other page here avoids.
    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          top: 0,
          maxWidth: _pageMaxWidth,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 34, bottom: 22),
                child: Text(
                  t.title,
                  style: AppText.display.copyWith(fontSize: 34),
                ),
              ),
              standingAsync.when(
                data: (data) => _Body(standing: data),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => Text(t.loadFailed, style: AppText.bodyDim),
              ),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.standing});

  final KycStanding standing;

  @override
  Widget build(BuildContext context) {
    return switch (standing.status) {
      .approved => _Approved(standing: standing),
      .inReview => _InReview(standing: standing),
      .rejected => _Rejected(standing: standing),
      .notStarted || .draft => _Gate(standing: standing),
    };
  }
}

/// Nothing submitted yet, or half-submitted: the two tiles and the button.
class _Gate extends HookConsumerWidget {
  const _Gate({required this.standing});

  final KycStanding standing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kyc;
    final isSubmitting = useState(false);
    final error = useState<String?>(null);

    Future<void> submit() async {
      error.value = null;
      isSubmitting.value = true;

      try {
        await ref.read(kycActionsProvider.notifier).submit();
      } catch (e) {
        error.value = e.toString();
      } finally {
        isSubmitting.value = false;
      }
    }

    final allowance = ref.watch(kycAllowanceProvider).asData?.value;
    final waiting = ref.watch(kycWaitingWithdrawalProvider).asData?.value;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Text(t.gateTitle, style: AppText.h2),
        const SizedBox(height: 8),
        Text(
          allowance == null
              ? t.gateBody(hours: standing.reviewEtaHours)
              : t.gateBodyAllowance(
                  used: _usd(allowance.usedUsd),
                  allowance: _usd(allowance.allowanceUsd),
                  hours: standing.reviewEtaHours,
                ),
          style: AppText.bodyDim.copyWith(fontSize: 13),
        ),
        if (allowance != null) ...[
          const SizedBox(height: 16),
          _AllowanceMeter(allowance: allowance),
        ],
        if (waiting != null) ...[
          const SizedBox(height: 16),
          _WaitingBanner(amount: waiting.amount),
        ],
        const SizedBox(height: 20),
        _DocumentSlots(standing: standing, isEnabled: !isSubmitting.value),
        Text(t.stored, style: AppText.captionFaint),
        const SizedBox(height: 4),
        Text(
          t.reviewIn(hours: standing.reviewEtaHours),
          style: AppText.captionFaint,
        ),
        if (!standing.hasBoth) ...[
          const SizedBox(height: 12),
          Text(t.bothNeeded, style: AppText.captionFaint),
        ],
        if (error.value != null) ...[
          const SizedBox(height: 12),
          Text(
            error.value!,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ],
        const SizedBox(height: 18),
        GoldButton(
          key: E2eKeys.kycSubmit,
          expand: true,
          onPressed: standing.canSubmit && !isSubmitting.value ? submit : null,
          child: Text(t.submit),
        ),
        if (allowance != null && allowance.remainingUsd > 0) ...[
          const SizedBox(height: 10),
          GhostButton(
            expand: true,
            onPressed: () =>
                unawaited(const WalletWithdrawRoute().push(context)),
            child: Text(
              t.withdrawRemainder(left: _usd(allowance.remainingUsd)),
            ),
          ),
        ],
      ],
    );
  }
}

String _usd(double value) => walletAmount(value, isCompact: true);

/// The mail a person sends to support about the identity check.
Uri kycSupportUri(String subject) => Uri(
  scheme: 'mailto',
  path: supportEmail,
  queryParameters: {'subject': subject},
);

/// The withdrawal that waits for this check and goes out by itself once it
/// passes, named wherever photos can still be added: the gate, the draft and a
/// rejection.
class _WaitingBanner extends StatelessWidget {
  const _WaitingBanner({required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    return RgNoticeBox(
      icon: Icons.hourglass_top_rounded,
      tone: .caution,
      child: Text(
        context.t.kyc.waitingBanner(amount: _usd(amount)),
        style: AppText.caption,
      ),
    );
  }
}

/// How much of the no-verification allowance is gone.
class _AllowanceMeter extends StatelessWidget {
  const _AllowanceMeter({required this.allowance});

  final KycAllowance allowance;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kyc;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        RgUsageBar(usage: allowance.usage, isHot: allowance.usage >= 1),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(
              t.meterUsed(used: _usd(allowance.usedUsd)),
              style: AppText.captionFaint,
            ),
            Text(
              t.meterAllowance(allowance: _usd(allowance.allowanceUsd)),
              style: AppText.captionFaint,
            ),
          ],
        ),
      ],
    );
  }
}

/// The two photographs. One an earlier review accepted is shown fixed, with no
/// control: only what needs another take can be uploaded.
class _DocumentSlots extends StatelessWidget {
  const _DocumentSlots({required this.standing, required this.isEnabled});

  final KycStanding standing;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        for (final kind in KycDocumentKind.values) ...[
          if (standing.documentOf(kind)?.status == .accepted)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: KycDocumentRow(
                kind: kind,
                document: standing.documentOf(kind),
              ),
            )
          else
            KycDocumentTile(
              kind: kind,
              document: standing.documentOf(kind),
              maxBytes: standing.maxDocumentBytes,
              isEnabled: isEnabled,
            ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _InReview extends ConsumerWidget {
  const _InReview({required this.standing});

  final KycStanding standing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kyc;
    final waiting = ref.watch(kycWaitingWithdrawalProvider).asData?.value;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            Expanded(child: Text(t.reviewTitle, style: AppText.h2)),
            Container(
              key: E2eKeys.kycStatusBadge,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Palette.caution.withValues(alpha: 0.14),
                borderRadius: const BorderRadius.all(Radius.circular(999)),
                border: Border.all(
                  color: Palette.caution.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                t.reviewBadge(hours: standing.reviewEtaHours),
                style: AppText.captionStrong.copyWith(color: Palette.caution),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          t.reviewIn(hours: standing.reviewEtaHours),
          style: AppText.bodyDim.copyWith(fontSize: 13),
        ),
        const SizedBox(height: 18),
        _DocumentSummary(standing: standing, isUploadTimeShown: true),
        const SizedBox(height: 16),
        if (waiting != null) ...[
          Text(t.reviewQueued, style: AppText.bodyDim.copyWith(fontSize: 13)),
          const SizedBox(height: 8),
        ],
        Text(t.reviewBody, style: AppText.captionFaint),
      ],
    );
  }
}

class _Approved extends ConsumerWidget {
  const _Approved({required this.standing});

  final KycStanding standing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kyc;

    Future<void> proceed() async {
      int? id;

      try {
        id = await ref.read(kycReleasedWithdrawalIdProvider.future);
      } catch (_) {
        // The withdrawals could not be read: the form is still a way forward.
        id = null;
      }

      if (!context.mounted) return;

      if (id == null) {
        unawaited(const WalletWithdrawRoute().push(context));
      } else {
        unawaited(WalletWithdrawStatusRoute(id).push(context));
      }
    }

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            const Icon(Icons.verified_rounded, color: Palette.green, size: 22),
            const SizedBox(width: 8),
            Expanded(child: Text(t.approvedTitle, style: AppText.h2)),
          ],
        ),
        const SizedBox(height: 8),
        Text(t.approvedBody, style: AppText.bodyDim.copyWith(fontSize: 13)),
        const SizedBox(height: 18),
        _DocumentSummary(standing: standing),
        const SizedBox(height: 18),
        GoldButton(
          key: E2eKeys.kycContinueWithdrawal,
          expand: true,
          onPressed: proceed,
          child: Text(t.backToWithdraw),
        ),
      ],
    );
  }
}

class _Rejected extends ConsumerWidget {
  const _Rejected({required this.standing});

  final KycStanding standing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kyc;
    final waiting = ref.watch(kycWaitingWithdrawalProvider).asData?.value;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Palette.red,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(t.rejectedTitle, style: AppText.h2)),
          ],
        ),
        const SizedBox(height: 8),
        Text(t.rejectedBody, style: AppText.bodyDim.copyWith(fontSize: 13)),
        if (standing.decisionNote != null) ...[
          const SizedBox(height: 8),
          Text(
            standing.decisionNote!,
            style: AppText.bodyDim.copyWith(fontSize: 13),
          ),
        ],
        if (waiting != null) ...[
          const SizedBox(height: 16),
          _WaitingBanner(amount: waiting.amount),
        ],
        const SizedBox(height: 18),
        _DocumentSlots(standing: standing, isEnabled: true),
        const _RetakeTips(),
        const SizedBox(height: 16),
        GhostButton(
          key: E2eKeys.kycTalkToSupport,
          expand: true,
          onPressed: () => unawaited(
            launchUrl(
              kycSupportUri(t.supportSubject),
              mode: .externalApplication,
            ),
          ),
          child: Text(t.talkToSupport),
        ),
      ],
    );
  }
}

/// What actually goes wrong with a photograph, said before it goes wrong again.
class _RetakeTips extends StatelessWidget {
  const _RetakeTips();

  @override
  Widget build(BuildContext context) {
    final t = context.t.kyc;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(t.retakeTitle, style: AppText.bodyStrong),
          const SizedBox(height: 8),
          for (final tip in [t.retakeTip1, t.retakeTip2, t.retakeTip3]) ...[
            Text('· $tip', style: AppText.captionFaint),
            const SizedBox(height: 4),
          ],
        ],
      ),
    );
  }
}

/// The two documents and where each stands, without an upload control.
class _DocumentSummary extends StatelessWidget {
  const _DocumentSummary({
    required this.standing,
    this.isUploadTimeShown = false,
  });

  final KycStanding standing;
  final bool isUploadTimeShown;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        for (final kind in KycDocumentKind.values)
          KycDocumentRow(
            kind: kind,
            document: standing.documentOf(kind),
            isUploadTimeShown: isUploadTimeShown,
          ),
      ],
    );
  }
}

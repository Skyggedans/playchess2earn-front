import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_provider.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/presentation/widgets/kyc_document_tile.dart';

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

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Text(t.gateTitle, style: AppText.h2),
        const SizedBox(height: 8),
        Text(
          t.gateBody(hours: standing.reviewEtaHours),
          style: AppText.bodyDim.copyWith(fontSize: 13),
        ),
        const SizedBox(height: 20),
        for (final kind in KycDocumentKind.values) ...[
          KycDocumentTile(
            kind: kind,
            document: standing.documentOf(kind),
            maxBytes: standing.maxDocumentBytes,
            isEnabled: !isSubmitting.value,
          ),
          const SizedBox(height: 12),
        ],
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
          expand: true,
          onPressed: standing.canSubmit && !isSubmitting.value ? submit : null,
          child: Text(t.submit),
        ),
      ],
    );
  }
}

class _InReview extends StatelessWidget {
  const _InReview({required this.standing});

  final KycStanding standing;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kyc;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            Expanded(child: Text(t.reviewTitle, style: AppText.h2)),
            Text(
              t.reviewPill,
              style: AppText.captionStrong.copyWith(color: Palette.caution),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          t.reviewIn(hours: standing.reviewEtaHours),
          style: AppText.bodyDim.copyWith(fontSize: 13),
        ),
        const SizedBox(height: 18),
        _DocumentSummary(standing: standing),
        const SizedBox(height: 16),
        Text(t.reviewBody, style: AppText.captionFaint),
      ],
    );
  }
}

class _Approved extends StatelessWidget {
  const _Approved({required this.standing});

  final KycStanding standing;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kyc;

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
      ],
    );
  }
}

class _Rejected extends StatelessWidget {
  const _Rejected({required this.standing});

  final KycStanding standing;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kyc;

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
        const SizedBox(height: 18),
        for (final kind in KycDocumentKind.values) ...[
          KycDocumentTile(
            kind: kind,
            document: standing.documentOf(kind),
            maxBytes: standing.maxDocumentBytes,
            isEnabled: true,
          ),
          const SizedBox(height: 12),
        ],
        const _RetakeTips(),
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
  const _DocumentSummary({required this.standing});

  final KycStanding standing;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kyc;

    return Column(
      mainAxisSize: .min,
      children: [
        for (final kind in KycDocumentKind.values) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    kind == .idDocument ? t.idDocument : t.selfie,
                    style: AppText.bodyStrong,
                  ),
                ),
                Text(
                  switch (standing.documentOf(kind)?.status) {
                    null => t.notUploaded,
                    .uploaded => t.statusUploaded,
                    .accepted => t.statusAccepted,
                    .rejected => t.statusRejected,
                  },
                  style: AppText.captionStrong.copyWith(
                    color: switch (standing.documentOf(kind)?.status) {
                      .accepted => Palette.green,
                      .rejected => Palette.red,
                      _ => Palette.inkDim,
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

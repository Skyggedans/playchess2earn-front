import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/fair_play/application/fair_play_consent_provider.dart';
import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';

/// The player's consent to the paid-mode fair-play checks (EG-825), and the
/// way back out of it.
///
/// Shown whether or not anything was agreed: unlike a brand consent, this one
/// gates a whole part of the product, and a player wondering why they are
/// asked before a paid session has to be able to find the answer here.
/// Withdrawing closes paid modes and nothing else.
class FairPlayConsentCard extends HookConsumerWidget {
  const FairPlayConsentCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.fairPlay.settings;
    final consent = ref.watch(fairPlayConsentProvider);

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(t.title, style: AppText.h3),
          const SizedBox(height: 6),
          Text(t.subtitle, style: AppText.caption),
          const SizedBox(height: 14),
          consent.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Text(
              t.loadFailed,
              style: AppText.caption.copyWith(color: Palette.red),
            ),
            data: (record) => _ConsentState(consent: record),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: .centerLeft,
            child: PfCardLink(
              label: t.link,
              onTap: () => const FairPlayRoute().push<void>(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsentState extends HookConsumerWidget {
  const _ConsentState({required this.consent});

  final FairPlayConsent consent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.fairPlay.settings;
    final isBusy = useState(false);
    final error = useState<String?>(null);
    final grant = consent.proctoring;

    if (grant == null) {
      return Text(t.none, style: AppText.captionStrong);
    }

    Future<void> withdraw() async {
      if (isBusy.value) return;

      isBusy.value = true;
      error.value = null;

      try {
        await ref
            .read(withdrawFairPlayConsentUseCaseProvider)
            .call(.proctoring);

        ref.invalidate(fairPlayConsentProvider);
      } catch (_) {
        if (context.mounted) error.value = t.withdrawFailed;
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    final message = error.value;
    final date = appDate('MMM d, y').format(grant.grantedAt.toLocal());

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          crossAxisAlignment: .start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(
                    t.given(date: date, version: grant.version),
                    style: AppText.captionStrong,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    consent.hasCurrentProctoring ? t.withdrawNote : t.outdated,
                    style: AppText.captionFaint,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            GhostButton(
              onPressed: isBusy.value ? null : withdraw,
              child: Text(t.withdraw),
            ),
          ],
        ),
        if (message != null) ...[
          const SizedBox(height: 6),
          Text(message, style: AppText.caption.copyWith(color: Palette.red)),
        ],
      ],
    );
  }
}

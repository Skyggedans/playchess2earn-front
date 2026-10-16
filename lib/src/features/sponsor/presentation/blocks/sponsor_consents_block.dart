import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// What this person has agreed to share with a brand, and the way back out.
///
/// Lives in Settings rather than on a mission card because a consent has to be
/// withdrawable from somewhere findable months later, long after whatever
/// tournament it was earned in has ended. Withdrawn rows stay listed with the
/// date: a record that erased itself would leave somebody unable to see what
/// they once agreed to, which is the opposite of what the record is for.
class SponsorConsentsBlock extends HookConsumerWidget {
  const SponsorConsentsBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.missions.consents;
    final consents = ref.watch(myConsentsProvider);

    // Nothing agreed to, nothing to say. A card explaining an empty list would
    // advertise the feature in the one place it should not be advertised.
    if ((consents.value ?? const []).isEmpty && !consents.hasError) {
      return const SizedBox.shrink();
    }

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
          consents.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Text(
              t.loadFailed,
              style: AppText.caption.copyWith(color: Palette.red),
            ),
            data: (rows) => Column(
              crossAxisAlignment: .stretch,
              mainAxisSize: .min,
              children: [
                for (final row in rows) _ConsentRow(consent: row),
                const SizedBox(height: 8),
                Text(t.keepsReward, style: AppText.captionFaint),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsentRow extends HookConsumerWidget {
  const _ConsentRow({required this.consent});

  final SponsorConsent consent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.missions.consents;
    final isBusy = useState(false);
    final error = useState<String?>(null);
    final withdrawnAt = consent.withdrawnAt;

    Future<void> withdraw() async {
      if (isBusy.value) return;

      isBusy.value = true;
      error.value = null;

      try {
        await ref.read(withdrawConsentUseCaseProvider)(consent.id);

        ref.invalidate(myConsentsProvider);
      } catch (_) {
        error.value = t.withdrawFailed;
      } finally {
        isBusy.value = false;
      }
    }

    final message = error.value;
    final granted = consent.grantedAt;

    // The two given after an event, not earned by a mission, say which they
    // are; a newsletter is what this list always meant and stays unlabelled.
    final purpose = SponsorConsentPurpose.fromWire(consent.purpose);
    final purposeLabel = purpose == .winnerBadge || purpose == .nameInMedia
        ? consentPurposeLabel(context, purpose)
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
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
                      consent.sponsorName ?? consent.purpose,
                      style: AppText.captionStrong,
                    ),
                    if (purposeLabel != null) ...[
                      const SizedBox(height: 2),
                      Text(purposeLabel, style: AppText.captionFaint),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      t.shares(shares: consent.shares),
                      style: AppText.captionFaint,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      withdrawnAt == null
                          ? t.granted(date: _on(granted))
                          : t.withdrawn(date: _on(withdrawnAt)),
                      style: AppText.captionFaint,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (withdrawnAt == null)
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
      ),
    );
  }
}

/// A date the record actually carries, or an em dash. An absent timestamp is
/// not the same as today, and printing today's date for one would put a claim
/// in a legal record that nothing supports.
String _on(DateTime? at) =>
    at == null ? '—' : formatEventDate(at, DateTime.now());

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/network/api/conflict.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// The question a sponsored event's winner is asked after it ends: may the
/// brand name them.
///
/// Nothing is pre-agreed and nothing is paid for it, and the card says both. It
/// draws nothing at all for anybody the server offers nothing to — a player who
/// did not place, an event nobody sponsored — so the rail of every other
/// tournament is unchanged. The wording under each row is the server's, shown
/// on request, because that exact text is what the agreement stores.
class MediaConsentCard extends HookConsumerWidget {
  const MediaConsentCard({super.key, required this._tournamentId});

  final String _tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.mediaConsent;
    final offers = ref.watch(mediaConsentOffersProvider(_tournamentId)).value;
    final first = offers?.firstOrNull;

    if (offers == null || first == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SurfaceCard(
        key: E2eKeys.mediaConsentCard,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            Text(t.title(brand: first.sponsorName), style: AppText.h3),
            const SizedBox(height: 6),
            Text(
              t.subtitle(brand: first.sponsorName, place: first.place),
              style: AppText.caption,
            ),
            const SizedBox(height: 14),
            for (final offer in offers)
              _OfferRow(offer: offer, tournamentId: _tournamentId),
            Text(t.footnote, style: AppText.captionFaint),
          ],
        ),
      ),
    );
  }
}

class _OfferRow extends HookConsumerWidget {
  const _OfferRow({required this._offer, required this._tournamentId});

  final MediaConsentOffer _offer;
  final String _tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.mediaConsent;
    final isBusy = useState(false);
    final isOpen = useState(false);
    final error = useState<String?>(null);
    final consentId = _offer.consentId;
    final grantedAt = _offer.grantedAt;
    final wire = _offer.purpose.wireName;

    void refresh() {
      ref.invalidate(mediaConsentOffersProvider(_tournamentId));
      ref.invalidate(myConsentsProvider);
    }

    Future<void> run(Future<void> Function() action, String failure) async {
      if (isBusy.value) return;

      isBusy.value = true;
      error.value = null;

      try {
        await action();
      } catch (e) {
        // Two first grants at once meet the server's unique key and the loser
        // gets a 409, but the agreement is on record: read it back instead of
        // telling the winner it failed.
        if (!isConflictError(e)) error.value = failure;
      } finally {
        refresh();
        isBusy.value = false;
      }
    }

    Future<void> allow() => run(
      () => ref.read(grantMediaConsentUseCaseProvider)(
        _offer.campaignId,
        _offer.purpose,
      ),
      t.saveFailed,
    );

    Future<void> withdraw(int id) => run(
      () => ref.read(withdrawConsentUseCaseProvider)(id),
      t.withdrawFailed,
    );

    final message = error.value;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  consentPurposeLabel(context, _offer.purpose) ?? wire,
                  style: AppText.captionStrong,
                ),
              ),
              const SizedBox(width: 12),
              if (_offer.isGranted && consentId != null)
                GhostButton(
                  key: E2eKeys.mediaConsentWithdraw(wire),
                  onPressed: isBusy.value ? null : () => withdraw(consentId),
                  child: Text(t.withdraw),
                )
              else
                GoldButton(
                  key: E2eKeys.mediaConsentAllow(wire),
                  onPressed: isBusy.value ? null : allow,
                  child: Text(t.allow),
                ),
            ],
          ),
          if (_offer.isGranted && grantedAt != null) ...[
            const SizedBox(height: 2),
            Text(
              t.allowed(date: formatEventDate(grantedAt, DateTime.now())),
              style: AppText.captionFaint,
            ),
          ],
          Align(
            alignment: .centerLeft,
            child: TextButton(
              onPressed: () => isOpen.value = !isOpen.value,
              child: Text(isOpen.value ? t.hideWording : t.readWording),
            ),
          ),
          if (isOpen.value) Text(_offer.text, style: AppText.caption),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(message, style: AppText.caption.copyWith(color: Palette.red)),
          ],
        ],
      ),
    );
  }
}

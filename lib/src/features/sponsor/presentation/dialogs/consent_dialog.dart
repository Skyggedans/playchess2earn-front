import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// What a brand is asking for, before any of it leaves. Returns true if agreed.
///
/// The wording comes from the server and is shown verbatim, because the exact
/// text on this screen is the text stored on the consent record — a client that
/// paraphrased it would leave a record of something nobody read. Nothing is
/// pre-ticked and the dialog opens with nothing selected: an agreement that
/// starts agreed is not one.
Future<bool?> showConsentDialog(
  BuildContext context, {
  required int missionId,
}) => showDialog<bool>(
  context: context,
  builder: (_) => _ConsentDialog(missionId: missionId),
);

class _ConsentDialog extends HookConsumerWidget {
  const _ConsentDialog({required this.missionId});

  final int missionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.missions.consent;
    final offer = ref.watch(consentOfferProvider(missionId));

    return offer.when(
      loading: () => const AlertDialog(
        content: SizedBox(
          width: 460,
          height: 120,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (_, _) => AlertDialog(
        content: SizedBox(
          width: 460,
          child: Text(
            t.loadFailed,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ),
        actions: [
          GhostButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t.decline),
          ),
        ],
      ),
      data: (data) => _Offer(missionId: missionId, offer: data),
    );
  }
}

class _Offer extends HookConsumerWidget {
  const _Offer({required this.missionId, required this.offer});

  final int missionId;
  final ConsentOffer offer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.missions.consent;
    final isBusy = useState(false);
    final error = useState<String?>(null);

    Future<void> agree() async {
      if (isBusy.value) return;

      isBusy.value = true;
      error.value = null;

      try {
        await ref.read(grantConsentUseCaseProvider)(missionId);

        ref.invalidate(myConsentsProvider);
        ref.invalidate(myMissionClaimsProvider);

        if (context.mounted) Navigator.of(context).pop(true);
      } catch (_) {
        error.value = t.failed;
      } finally {
        isBusy.value = false;
      }
    }

    final message = error.value;

    return AlertDialog(
      title: Text(t.title(brand: offer.sponsorName)),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              // Verbatim, and the only place this text is authored. It is what
              // the record stores.
              Text(offer.text, style: AppText.caption),
              const SizedBox(height: 14),
              Text(t.shares.toUpperCase(), style: AppText.label),
              const SizedBox(height: 4),
              // The enumerated fields, not a purpose word. "Marketing" is not
              // something anybody can meaningfully agree to.
              Text(offer.shares, style: AppText.captionStrong),
              const SizedBox(height: 14),
              Text(
                t.version(version: offer.textVersion),
                style: AppText.captionFaint,
              ),
              if (message != null) ...[
                const SizedBox(height: 12),
                Text(
                  message,
                  style: AppText.caption.copyWith(color: Palette.red),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        GhostButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(t.decline),
        ),
        GoldButton(
          onPressed: isBusy.value ? null : agree,
          child: Text(t.agree),
        ),
      ],
    );
  }
}

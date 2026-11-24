import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/network/api/conflict.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/fair_play/application/fair_play_consent_provider.dart';

/// Asks for consent to the paid-mode fair-play checks (EG-825) before the
/// first paid entry, and again when the text moves to a new version.
///
/// Version 1 covers what is live and nothing else: move telemetry, the
/// statistical analysis of solve times, payouts after review and refusal with
/// an appeal. One box, unticked, which Accept waits on — a consent that is
/// pre-ticked or bundled is not one.
///
/// Answers true once the consent is recorded; false for Not now, and for the
/// link, which leaves for the fair-play page and takes the entry with it.
class FairPlayConsentDialog extends HookConsumerWidget {
  const FairPlayConsentDialog({super.key, required this._version});

  /// The version of the text the player is shown and agrees to.
  final int _version;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.fairPlay.consent;
    final isChecked = useState(false);
    final isBusy = useState(false);
    final error = useState<String?>(null);

    // The text on screen. A grant of a version that is no longer current is
    // refused with a 409, and the player is shown the new one to read.
    final version = useState(_version);

    Future<void> accept() async {
      if (isBusy.value) return;

      isBusy.value = true;
      error.value = null;

      try {
        await ref
            .read(grantFairPlayConsentUseCaseProvider)
            .call(scope: .proctoring, version: version.value);

        ref.invalidate(fairPlayConsentProvider);

        if (context.mounted) Navigator.of(context).pop(true);
      } catch (failure) {
        if (!context.mounted) return;

        if (isConflictError(failure)) {
          await _showCurrentVersion(ref, version);

          if (!context.mounted) return;

          isChecked.value = false;
          error.value = t.changed;
        } else {
          error.value = t.failed;
        }

        isBusy.value = false;
      }
    }

    void readMore() {
      final router = GoRouter.of(context);

      // The page sits under the shell, beneath every dialog; it can only be
      // read once they are out of the way.
      Navigator.of(context).popUntil((route) => route is! PopupRoute);
      router.push(const FairPlayRoute().location);
    }

    final message = error.value;

    return Dialog(
      backgroundColor: Palette.navy2,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 30,
                color: Palette.green,
              ),
              const SizedBox(height: 10),
              Text(t.title, style: AppText.h2, textAlign: .center),
              const SizedBox(height: 8),
              Text(t.lede, style: AppText.bodyDim, textAlign: .center),
              const SizedBox(height: 18),
              _Point(icon: Icons.sensors_outlined, text: t.telemetry),
              _Point(icon: Icons.query_stats_outlined, text: t.timing),
              _Point(icon: Icons.schedule_outlined, text: t.payouts),
              _Point(icon: Icons.gavel_outlined, text: t.refusal),
              const SizedBox(height: 4),
              Align(
                alignment: .centerLeft,
                child: PfCardLink(label: t.readMore, onTap: readMore),
              ),
              const SizedBox(height: 16),
              _AgreeRow(
                isChecked: isChecked.value,
                label: t.agree,
                onChanged: (value) => isChecked.value = value,
              ),
              const SizedBox(height: 6),
              Text(
                t.version(version: version.value),
                style: AppText.captionFaint,
                textAlign: .end,
              ),
              if (message != null) ...[
                const SizedBox(height: 10),
                Text(
                  message,
                  style: AppText.caption.copyWith(color: Palette.red),
                ),
              ],
              const SizedBox(height: 16),
              GoldButton(
                expand: true,
                isBusy: isBusy.value,
                onPressed: isChecked.value && !isBusy.value ? accept : null,
                child: Text(t.accept),
              ),
              const SizedBox(height: 10),
              GhostButton(
                expand: true,
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(t.notNow),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Re-reads the record after a 409 and puts its current version on screen.
/// A read that fails too leaves the old number: the next Accept gets the same
/// 409 and tries again.
Future<void> _showCurrentVersion(
  WidgetRef ref,
  ValueNotifier<int> version,
) async {
  try {
    final consent = await ref.read(getFairPlayConsentUseCaseProvider).call();

    version.value = consent.currentVersion;
  } catch (_) {
    // See above.
  }
}

/// One thing version 1 covers: a green glyph beside the sentence.
class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Icon(icon, size: 16, color: Palette.green),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppText.caption.copyWith(fontSize: 13, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/// The one box — the whole row ticks it.
class _AgreeRow extends StatelessWidget {
  const _AgreeRow({
    required this.isChecked,
    required this.label,
    required this.onChanged,
  });

  final bool isChecked;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!isChecked),
      borderRadius: AppRadii.brSm,
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Checkbox(
            value: isChecked,
            onChanged: (value) => onChanged(value ?? false),
            visualDensity: .compact,
            materialTapTargetSize: .shrinkWrap,
            side: const BorderSide(color: Palette.lineStrong),
            activeColor: Palette.yellow,
            checkColor: Palette.onPrimary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                label,
                style: AppText.caption.copyWith(
                  fontSize: 13,
                  height: 1.45,
                  color: Palette.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows the consent dialog for [version]; true once consent is recorded.
Future<bool> showFairPlayConsentDialog(
  BuildContext context, {
  required int version,
}) async {
  final isGranted = await showDialog<bool>(
    context: context,
    builder: (_) => FairPlayConsentDialog(version: version),
  );

  return isGranted ?? false;
}

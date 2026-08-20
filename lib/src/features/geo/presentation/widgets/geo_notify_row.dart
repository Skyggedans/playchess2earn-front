import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/geo/application/geo_provider.dart';

/// "Tell me when you launch here" (mockup `.notify-row`).
///
/// Once submitted it swaps for the confirmation and stays there — including when
/// the request failed. The endpoint answers 204 for a duplicate and an unknown
/// region alike by design, so there is no outcome worth reporting, and reporting
/// one would be the second unhelpful thing this screen said in a row.
class GeoNotifyRow extends HookConsumerWidget {
  const GeoNotifyRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.geo.block;
    final controller = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final isSent = useState(false);
    final isBusy = useState(false);

    if (isSent.value) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          mainAxisSize: .min,
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 16,
              color: Palette.green,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                t.notifyDone,
                style: AppText.body.copyWith(fontSize: 13.5),
              ),
            ),
          ],
        ),
      );
    }

    Future<void> submit() async {
      if (!formKey.currentState!.validate()) return;

      isBusy.value = true;

      try {
        await ref
            .read(joinGeoWaitlistUseCaseProvider)
            .call(controller.text.trim());
      } catch (_) {
        // Deliberately swallowed — see the class comment.
      }

      if (!context.mounted) return;

      isBusy.value = false;
      isSent.value = true;
    }

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Row(
              crossAxisAlignment: .start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controller,
                    keyboardType: .emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: .go,
                    onFieldSubmitted: (_) => submit(),
                    style: AppText.body.copyWith(
                      fontSize: 15,
                      color: Palette.ink,
                    ),
                    decoration: InputDecoration(hintText: t.emailHint),
                    validator: (text) {
                      final value = text?.trim() ?? '';

                      if (value.isEmpty || !value.contains('@')) {
                        return t.invalidEmail;
                      }

                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                GoldButton(
                  onPressed: isBusy.value ? null : submit,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 13,
                  ),
                  child: isBusy.value
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Palette.onPrimary,
                          ),
                        )
                      : Text(t.notifyCta),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.notifyHint,
            style: AppText.captionFaint.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

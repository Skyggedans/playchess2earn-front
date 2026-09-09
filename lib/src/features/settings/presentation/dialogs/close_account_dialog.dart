import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/integration/profile.dart';

/// The close-account confirmation: disables the account on the backend, signs
/// the user out and returns to the home page.
class CloseAccountDialog extends HookConsumerWidget {
  const CloseAccountDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.danger.dialog;
    final isClosing = useState(false);
    final error = useState<String?>(null);

    // The refusal is drawn inside the dialog rather than thrown at a snackbar:
    // this one is irreversible, the dialog stays open on failure, and a message
    // behind a dialog that has already closed is a message nobody reads.
    Future<void> close() async {
      isClosing.value = true;
      error.value = null;

      try {
        await ref.read(profileActionsProvider.notifier).deleteAccount();

        if (context.mounted) {
          context.go('/');
        }
      } catch (_) {
        error.value = t.failed;
      } finally {
        if (context.mounted) isClosing.value = false;
      }
    }

    return Dialog(
      backgroundColor: Palette.navy2,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Text(t.title, style: AppText.h2.copyWith(color: Palette.red)),
              const SizedBox(height: 8),
              Text(t.body, style: AppText.bodyDim.copyWith(fontSize: 13)),
              if (error.value case final message?) ...[
                const SizedBox(height: 12),
                Text(
                  message,
                  style: AppText.bodyStrong.copyWith(color: Palette.red),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: .end,
                children: [
                  GhostButton(
                    onPressed: isClosing.value
                        ? null
                        : () => Navigator.of(context).pop(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Text(t.cancel, style: AppText.bodyStrong),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: isClosing.value ? null : close,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: const BoxDecoration(
                        color: Palette.redFill16,
                        borderRadius: AppRadii.brMd,
                      ),
                      child: isClosing.value
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Palette.red,
                              ),
                            )
                          : Text(
                              t.confirm,
                              style: AppText.bodyStrong.copyWith(
                                color: Palette.red,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// `AddFundsModal` (`home.jsx`) — a small deposit dialog with demo top-ups.
///
/// Shown as a modal route ([AddFundsRoute]). The top-up buttons are inert for
/// now (no wallet/balance backend yet) and simply dismiss the dialog; wire them
/// to the balance provider once it lands.
class AddFundsDialog extends StatelessWidget {
  const AddFundsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;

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
              Text(l10n.home.addFunds.title, style: AppText.h2),
              const SizedBox(height: 8),
              Text(
                l10n.home.addFunds.description,
                style: AppText.bodyDim.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 18),
              Row(
                spacing: 8,
                children: [
                  for (final v in [10, 25, 50])
                    Expanded(
                      child: GhostButton(
                        expand: true,
                        onPressed: () => Navigator.of(context).pop(),
                        child: Row(
                          mainAxisSize: .min,
                          mainAxisAlignment: .center,
                          children: [
                            const Text('+'),
                            const SizedBox(width: 4),
                            Coin(size: 12, color: Palette.ink),
                            Text(' $v'),
                          ],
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

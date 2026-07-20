import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/due_process_card.dart';

/// The fair-play rules, as a dialog: how the trust score works and how a case is
/// decided. Reuses the Reputation tab's own copy — it invents no rules of its
/// own.
///
/// A dialog rather than a link because its one caller is the lockout screen,
/// which replaces every route: anywhere it could navigate to is unreachable
/// while the account is locked.
class FairPlayRulesDialog extends StatelessWidget {
  const FairPlayRulesDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final rep = context.t.user.profile.reputation;

    return Dialog(
      backgroundColor: Palette.navy1,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Text(
                rep.description,
                style: AppText.bodyDim.copyWith(fontSize: 14, height: 1.55),
              ),
              const SizedBox(height: 18),
              const DueProcessCard(),
            ],
          ),
        ),
      ),
    );
  }
}

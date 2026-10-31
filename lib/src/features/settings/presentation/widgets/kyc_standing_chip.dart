import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/kyc/integration/providers.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';

/// Where the account stands on identity verification, in the words and the
/// colour every settings surface reports it with.
///
/// One mapping rather than one per surface: the chip in the Payments header
/// and the row in Security are the same claim about the same account, and two
/// copies of a status ladder drift.
({String label, Color color}) kycStandingTone(
  BuildContext context,
  KycStatus? status,
) {
  final t = context.t.kyc;

  return switch (status) {
    .approved => (label: t.settingsApproved, color: Palette.green),
    .inReview => (label: t.settingsInReview, color: Palette.caution),
    .rejected => (label: t.settingsRejected, color: Palette.red),
    // A standing that has not arrived yet, and an account with no row at all,
    // answer the same way: not verified. Neither may read as verified.
    _ => (label: t.settingsNotStarted, color: Palette.inkDim),
  };
}

/// The Payments header's chip: where verification stands, where the player
/// asking whether they can withdraw is already looking.
class KycStandingChip extends ConsumerWidget {
  const KycStandingChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standing = kycStandingTone(
      context,
      ref.watch(kycStandingProvider).asData?.value.status,
    );

    return SettingsChip(text: standing.label, color: standing.color);
  }
}

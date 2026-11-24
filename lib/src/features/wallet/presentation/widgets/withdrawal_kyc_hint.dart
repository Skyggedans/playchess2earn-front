import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/kyc/integration/providers.dart';

/// One quiet line on the deposit step: taking money out needs a one-time ID
/// check, said before it goes in rather than at the withdrawal (EG-845), with
/// the way to the check beside it.
///
/// Information, not a warning, so no caution colour. Nothing is drawn once
/// the check is approved, nor while its standing is unknown — a line that
/// might be wrong is worse than none.
class WithdrawalKycHint extends ConsumerWidget {
  const WithdrawalKycHint({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet.deposit;
    final standing = ref.watch(kycStandingProvider).asData?.value;

    if (standing == null ||
        standing.isVerified ||
        standing.status == .approved) {
      return const SizedBox.shrink();
    }

    final style = AppText.caption.copyWith(color: Palette.inkFaint);

    return Row(
      crossAxisAlignment: .center,
      spacing: 6,
      children: [
        const Icon(Icons.shield_outlined, size: 14, color: Palette.inkFaint),
        Flexible(child: Text(t.kycNote, style: style)),
        TextButton(
          key: E2eKeys.depositKycVerify,
          onPressed: () => const VerificationRoute().go(context),
          style: TextButton.styleFrom(
            tapTargetSize: .shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: Size.zero,
          ),
          child: Text(
            t.kycVerify,
            style: AppText.captionStrong.copyWith(color: Palette.yellow),
          ),
        ),
      ],
    );
  }
}

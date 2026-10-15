import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// The no-verification allowance as the withdrawal quote states it.
class KycAllowance {
  const KycAllowance({
    required this.usedUsd,
    required this.allowanceUsd,
    required this.remainingUsd,
  });

  final double usedUsd;
  final double allowanceUsd;
  final double remainingUsd;

  /// How full the allowance is, 0..1.
  double get usage =>
      allowanceUsd <= 0 ? 1 : (usedUsd / allowanceUsd).clamp(0.0, 1.0);
}

/// The allowance, or null when none is in force (not enforced, already
/// verified, no network, or the quote has not arrived).
///
/// The quote is the one owner of these figures; the KYC standing has none.
final kycAllowanceProvider = FutureProvider.autoDispose<KycAllowance?>((
  ref,
) async {
  final networks = await ref.watch(walletNetworksProvider.future);
  final network = networks.firstOrNull?.network;

  if (network == null) return null;

  final quote = await ref.watch(walletWithdrawalQuoteProvider(network).future);
  final allowance = quote.unverifiedAllowanceUsd;

  if (allowance == null) return null;

  return KycAllowance(
    usedUsd: quote.unverifiedUsedUsd ?? 0,
    allowanceUsd: allowance,
    remainingUsd: quote.unverifiedRemainingUsd ?? 0,
  );
});

/// The withdrawal waiting for this check, if there is one.
final kycWaitingWithdrawalProvider =
    FutureProvider.autoDispose<WalletWithdrawal?>((ref) async {
      final withdrawals = await ref.watch(walletWithdrawalsProvider.future);

      return withdrawals.where((w) => w.status == .awaitingKyc).firstOrNull;
    });

/// The id of the newest not-settled withdrawal a verification released, or
/// null when there is none and "Continue" should open the form.
final kycReleasedWithdrawalIdProvider = FutureProvider.autoDispose<int?>((
  ref,
) async {
  final withdrawals = await ref.watch(walletWithdrawalsProvider.future);
  final released =
      withdrawals.where((w) => w.kycReleasedAt != null && !w.isSettled).toList()
        ..sort(
          (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
              .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
        );

  return released.firstOrNull?.id;
});

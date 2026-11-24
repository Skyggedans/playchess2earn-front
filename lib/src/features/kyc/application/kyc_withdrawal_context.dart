import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_allowance.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'kyc_withdrawal_context.g.dart';

/// The allowance, or null when none is in force (not enforced, already
/// verified, withdrawals switched off, no network, or no quote yet) — or when
/// it is zero, the default since EG-843, where no money leaves before the
/// check and there is no allowance to state.
///
/// The quote is the one owner of these figures; the KYC standing has none.
/// `GET /wallet/networks` lists only the networks the deployment has enabled
/// (the back filters), so the first one is an enabled network.
@riverpod
Future<KycAllowance?> kycAllowance(Ref ref) async {
  final networks = await ref.watch(walletNetworksProvider.future);
  final network = networks.firstOrNull?.network;

  if (network == null) return null;

  final quote = await ref.watch(walletWithdrawalQuoteProvider(network).future);
  final allowance = quote.unverifiedAllowanceUsd;

  if (!quote.areWithdrawalsEnabled || allowance == null || allowance <= 0) {
    return null;
  }

  return KycAllowance(
    usedUsd: quote.unverifiedUsedUsd ?? 0,
    allowanceUsd: allowance,
    remainingUsd: quote.unverifiedRemainingUsd ?? 0,
  );
}

/// The withdrawal waiting for this check, if there is one.
@riverpod
Future<WalletWithdrawal?> kycWaitingWithdrawal(Ref ref) async {
  final withdrawals = await ref.watch(walletWithdrawalsProvider.future);

  return withdrawals.where((w) => w.status == .awaitingKyc).firstOrNull;
}

/// The id of the newest not-settled withdrawal a verification released, or
/// null when there is none and "Continue" should open the form.
@riverpod
Future<int?> kycReleasedWithdrawalId(Ref ref) async {
  final withdrawals = await ref.watch(walletWithdrawalsProvider.future);
  final epoch = DateTime.fromMillisecondsSinceEpoch(0);
  final released =
      withdrawals.where((w) => w.kycReleasedAt != null && !w.isSettled).toList()
        ..sort(
          (a, b) => (b.createdAt ?? epoch).compareTo(a.createdAt ?? epoch),
        );

  return released.firstOrNull?.id;
}

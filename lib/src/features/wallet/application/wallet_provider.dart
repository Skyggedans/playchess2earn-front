import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/wallet/data/api/wallet_api.dart';
import 'package:playchess2earn/src/features/wallet/data/repositories/wallet_repository_impl.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/create_wallet_withdrawal_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_balance_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_deposit_address_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_deposits_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_networks_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_transactions_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_withdrawal_quote_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_withdrawals_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'wallet_provider.g.dart';

/// Every wallet endpoint is user-scoped, so the reads carry the JWT.
@riverpod
WalletRepository walletRepository(Ref ref) => WalletRepositoryImpl(
  api: WalletApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetWalletBalanceUseCase getWalletBalanceUseCase(Ref ref) =>
    GetWalletBalanceUseCase(repository: ref.read(walletRepositoryProvider));

@riverpod
GetWalletTransactionsUseCase getWalletTransactionsUseCase(Ref ref) =>
    GetWalletTransactionsUseCase(
      repository: ref.read(walletRepositoryProvider),
    );

@riverpod
GetWalletDepositAddressUseCase getWalletDepositAddressUseCase(Ref ref) =>
    GetWalletDepositAddressUseCase(
      repository: ref.read(walletRepositoryProvider),
    );

@riverpod
GetWalletNetworksUseCase getWalletNetworksUseCase(Ref ref) =>
    GetWalletNetworksUseCase(repository: ref.read(walletRepositoryProvider));

@riverpod
GetWalletDepositsUseCase getWalletDepositsUseCase(Ref ref) =>
    GetWalletDepositsUseCase(repository: ref.read(walletRepositoryProvider));

@riverpod
GetWalletWithdrawalsUseCase getWalletWithdrawalsUseCase(Ref ref) =>
    GetWalletWithdrawalsUseCase(repository: ref.read(walletRepositoryProvider));

@riverpod
GetWalletWithdrawalQuoteUseCase getWalletWithdrawalQuoteUseCase(Ref ref) =>
    GetWalletWithdrawalQuoteUseCase(
      repository: ref.read(walletRepositoryProvider),
    );

@riverpod
CreateWalletWithdrawalUseCase createWalletWithdrawalUseCase(Ref ref) =>
    CreateWalletWithdrawalUseCase(
      repository: ref.read(walletRepositoryProvider),
    );

/// The signed-in user's off-chain USD balance.
@riverpod
Future<WalletBalance> walletBalance(Ref ref) =>
    ref.read(getWalletBalanceUseCaseProvider).call();

/// The signed-in user's ledger movements, newest first.
@riverpod
Future<List<WalletTransaction>> walletTransactions(Ref ref) =>
    ref.read(getWalletTransactionsUseCaseProvider).call();

/// The signed-in user's inbound deposits, newest first.
@riverpod
Future<List<WalletDeposit>> walletDeposits(Ref ref) =>
    ref.read(getWalletDepositsUseCaseProvider).call();

/// The signed-in user's withdrawals, newest first.
@riverpod
Future<List<WalletWithdrawal>> walletWithdrawals(Ref ref) =>
    ref.read(getWalletWithdrawalsUseCaseProvider).call();

/// The chains this deployment accepts. A network the backend hasn't enabled is
/// never offered, so the client can't ask for one (which is a rejected request).
@riverpod
Future<List<WalletNetworkInfo>> walletNetworks(Ref ref) =>
    ref.read(getWalletNetworksUseCaseProvider).call();

/// What a withdrawal of [amount] on [network] would cost this user. Re-fetched
/// as the amount changes, so the form always shows the rule the server applies.
@riverpod
Future<WalletWithdrawalQuote> walletWithdrawalQuote(
  Ref ref,
  WalletNetwork network, {
  double? amount,
}) => ref
    .read(getWalletWithdrawalQuoteUseCaseProvider)
    .call(network: network, amount: amount);

/// The deposit address for [network], derived on first request.
@riverpod
Future<WalletDepositAddress> walletDepositAddress(
  Ref ref,
  WalletNetwork network,
) => ref.read(getWalletDepositAddressUseCaseProvider).call(network: network);

/// Wallet mutations (withdraw); refreshes the reads it affects. keepAlive so the
/// notifier outlives the fire-and-forget call.
@Riverpod(keepAlive: true)
class WalletActions extends _$WalletActions {
  @override
  void build() {}

  Future<WalletWithdrawal> withdraw({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
  }) async {
    final withdrawal = await ref
        .read(createWalletWithdrawalUseCaseProvider)
        .call(
          network: network,
          token: token,
          toAddress: toAddress,
          amount: amount,
        );

    _invalidate();

    return withdrawal;
  }

  void _invalidate() {
    ref.invalidate(walletBalanceProvider);
    ref.invalidate(walletWithdrawalsProvider);
    ref.invalidate(walletTransactionsProvider);
  }
}

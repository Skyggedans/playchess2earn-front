import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/wallet/data/api/wallet_api.dart';
import 'package:playchess2earn/src/features/wallet/data/repositories/wallet_repository_impl.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/cancel_wallet_deposit_intent_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/cancel_wallet_withdrawal_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/create_wallet_deposit_intent_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/create_wallet_withdrawal_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_active_deposit_intents_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_auto_withdrawal_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_balance_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_deposit_address_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_deposit_intent_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_deposits_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_networks_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_transactions_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_withdrawal_quote_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_withdrawals_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/request_wallet_withdrawal_code_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/save_wallet_auto_withdrawal_use_case.dart';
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
CreateWalletDepositIntentUseCase createWalletDepositIntentUseCase(Ref ref) =>
    CreateWalletDepositIntentUseCase(
      repository: ref.read(walletRepositoryProvider),
    );

@riverpod
GetWalletActiveDepositIntentsUseCase getWalletActiveDepositIntentsUseCase(
  Ref ref,
) => GetWalletActiveDepositIntentsUseCase(
  repository: ref.read(walletRepositoryProvider),
);

@riverpod
GetWalletDepositIntentUseCase getWalletDepositIntentUseCase(Ref ref) =>
    GetWalletDepositIntentUseCase(
      repository: ref.read(walletRepositoryProvider),
    );

@riverpod
CancelWalletDepositIntentUseCase cancelWalletDepositIntentUseCase(Ref ref) =>
    CancelWalletDepositIntentUseCase(
      repository: ref.read(walletRepositoryProvider),
    );

@riverpod
CancelWalletWithdrawalUseCase cancelWalletWithdrawalUseCase(Ref ref) =>
    CancelWalletWithdrawalUseCase(
      repository: ref.read(walletRepositoryProvider),
    );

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

@riverpod
RequestWalletWithdrawalCodeUseCase requestWalletWithdrawalCodeUseCase(
  Ref ref,
) => RequestWalletWithdrawalCodeUseCase(
  repository: ref.read(walletRepositoryProvider),
);

@riverpod
GetWalletAutoWithdrawalUseCase getWalletAutoWithdrawalUseCase(Ref ref) =>
    GetWalletAutoWithdrawalUseCase(
      repository: ref.read(walletRepositoryProvider),
    );

@riverpod
SaveWalletAutoWithdrawalUseCase saveWalletAutoWithdrawalUseCase(Ref ref) =>
    SaveWalletAutoWithdrawalUseCase(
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

/// The caller's still-open deposit requests. Empty is the normal case; the
/// deposit page reads it once on entry to resume the step it left off on.
@riverpod
Future<List<WalletDepositIntent>> walletActiveDepositIntents(Ref ref) =>
    ref.read(getWalletActiveDepositIntentsUseCaseProvider).call();

/// One deposit request's current state — polled while the deposit page is open.
@riverpod
Future<WalletDepositIntent> walletDepositIntent(Ref ref, int id) =>
    ref.read(getWalletDepositIntentUseCaseProvider).call(id: id);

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

/// The caller's withdrawal limits with no amount asked about — what the Wallet
/// tab's no-KYC row draws. Null when the deployment accepts no network.
///
/// The no-verification allowance is the user's, not the chain's, so the first
/// network `GET /wallet/networks` lists (only enabled ones are) answers for all.
@riverpod
Future<WalletWithdrawalQuote?> walletWithdrawalLimits(Ref ref) async {
  final networks = await ref.watch(walletNetworksProvider.future);
  final network = networks.firstOrNull?.network;

  if (network == null) return null;

  return ref.watch(walletWithdrawalQuoteProvider(network).future);
}

/// The deposit address for [network], derived on first request.
@riverpod
Future<WalletDepositAddress> walletDepositAddress(
  Ref ref,
  WalletNetwork network,
) => ref.read(getWalletDepositAddressUseCaseProvider).call(network: network);

/// The caller's standing auto-withdrawal instruction, with the floor the server
/// enforces and the destinations it will accept.
@riverpod
Future<WalletAutoWithdrawal> walletAutoWithdrawal(Ref ref) =>
    ref.read(getWalletAutoWithdrawalUseCaseProvider).call();

/// Wallet mutations (withdraw); refreshes the reads it affects. keepAlive so the
/// notifier outlives the fire-and-forget call.
@Riverpod(keepAlive: true)
class WalletActions extends _$WalletActions {
  @override
  void build() {}

  /// Asks the server to e-mail a code for this exact withdrawal.
  ///
  /// Nothing is invalidated: no money has moved and no list has changed —
  /// something is merely on its way to an inbox.
  Future<WalletWithdrawalCode> requestWithdrawalCode({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
    bool awaitVerification = false,
  }) => ref
      .read(requestWalletWithdrawalCodeUseCaseProvider)
      .call(
        network: network,
        token: token,
        toAddress: toAddress,
        amount: amount,
        awaitVerification: awaitVerification,
      );

  Future<WalletWithdrawal> withdraw({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
    String? confirmationCode,
    bool awaitVerification = false,
  }) async {
    final withdrawal = await ref
        .read(createWalletWithdrawalUseCaseProvider)
        .call(
          network: network,
          token: token,
          toAddress: toAddress,
          amount: amount,
          confirmationCode: confirmationCode,
          awaitVerification: awaitVerification,
        );

    _invalidate();

    return withdrawal;
  }

  /// Cancels a withdrawal that has not gone out. The hold comes back to the
  /// balance, so the balance, the list and the ledger are all stale.
  Future<WalletWithdrawal> cancelWithdrawal(int id) async {
    final withdrawal = await ref
        .read(cancelWalletWithdrawalUseCaseProvider)
        .call(id: id);

    _invalidate();

    return withdrawal;
  }

  /// What the server says about this exact amount, asked once before the
  /// request is filed.
  ///
  /// Not [walletWithdrawalQuoteProvider]: that family is keyed by the amount,
  /// so watching it from a form would fetch a quote per keystroke. This is the
  /// one-shot the confirmation step asks for, and its answer is the last thing
  /// checked before money moves.
  Future<WalletWithdrawalQuote> checkWithdrawal({
    required WalletNetwork network,
    required double amount,
  }) => ref
      .read(getWalletWithdrawalQuoteUseCaseProvider)
      .call(network: network, amount: amount);

  Future<WalletAutoWithdrawal> saveAutoWithdrawal({
    required bool isEnabled,
    required double thresholdUsd,
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
  }) async {
    final saved = await ref
        .read(saveWalletAutoWithdrawalUseCaseProvider)
        .call(
          isEnabled: isEnabled,
          thresholdUsd: thresholdUsd,
          network: network,
          token: token,
          toAddress: toAddress,
        );

    ref.invalidate(walletAutoWithdrawalProvider);

    return saved;
  }

  Future<WalletDepositIntent> openDeposit({
    required WalletNetwork network,
    required WalletToken token,
    required double expectedAmountUsd,
  }) async {
    final intent = await ref
        .read(createWalletDepositIntentUseCaseProvider)
        .call(
          network: network,
          token: token,
          expectedAmountUsd: expectedAmountUsd,
        );

    ref.invalidate(walletActiveDepositIntentsProvider);

    return intent;
  }

  Future<WalletDepositIntent> cancelDeposit(int id) async {
    final intent = await ref
        .read(cancelWalletDepositIntentUseCaseProvider)
        .call(id: id);

    ref.invalidate(walletActiveDepositIntentsProvider);
    ref.invalidate(walletDepositIntentProvider(id));

    return intent;
  }

  /// Called when a deposit reaches a terminal state: the money has moved, so
  /// every read of it is stale. `walletDeposits` was previously invalidated by
  /// nothing at all.
  void depositSettled() {
    ref.invalidate(walletBalanceProvider);
    ref.invalidate(walletDepositsProvider);
    ref.invalidate(walletTransactionsProvider);
  }

  /// Called when a withdrawal reaches a terminal state while its status screen
  /// is open: the hold is either gone from the balance or back on it, so the
  /// buckets the header draws are stale.
  void withdrawalSettled() {
    ref.invalidate(walletBalanceProvider);
    ref.invalidate(walletTransactionsProvider);
  }

  void _invalidate() {
    ref.invalidate(walletBalanceProvider);
    ref.invalidate(walletWithdrawalsProvider);
    ref.invalidate(walletTransactionsProvider);
  }
}

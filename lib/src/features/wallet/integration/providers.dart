// The wallet balance, exposed to other features (the header pill, the home
// create-game stake) so they read one real balance instead of a local stub.
export 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart'
    show walletBalanceProvider;
export 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart'
    show WalletBalance;

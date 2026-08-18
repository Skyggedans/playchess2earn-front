import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class GetWalletWithdrawalQuoteUseCase {
  const GetWalletWithdrawalQuoteUseCase({required this._repository});

  final WalletRepository _repository;

  Future<WalletWithdrawalQuote> call({
    required WalletNetwork network,
    double? amount,
  }) => _repository.getWithdrawalQuote(network: network, amount: amount);
}

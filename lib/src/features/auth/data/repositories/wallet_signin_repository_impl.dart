import 'package:playchess2earn/src/features/auth/data/datasources/wallet_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/wallet_signin_repository.dart';

class WalletSignInRepositoryImpl implements WalletSignInRepository {
  WalletSignInRepositoryImpl(this._dataSource);

  final WalletSignInDataSource _dataSource;

  @override
  Future<(String accessToken, String? refreshToken)> signIn() async {
    final tokens = await _dataSource.signIn();

    return (tokens.accessToken, tokens.refreshToken);
  }
}

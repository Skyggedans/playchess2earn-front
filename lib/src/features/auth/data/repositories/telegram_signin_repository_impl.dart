import 'package:playchess2earn/src/features/auth/data/datasources/telegram_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/telegram_signin_repository.dart';

class TelegramSignInRepositoryImpl implements TelegramSignInRepository {
  TelegramSignInRepositoryImpl(this._dataSource);

  final TelegramSignInDataSource _dataSource;

  @override
  Future<(String accessToken, String? refreshToken)> signIn(
    String initData,
  ) async {
    final tokens = await _dataSource.signIn(initData);

    return (tokens.accessToken, tokens.refreshToken);
  }
}

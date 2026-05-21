import 'package:playchess2earn/src/features/auth/data/datasources/google_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';

class GoogleSignInRepositoryImpl implements GoogleSignInRepository {
  GoogleSignInRepositoryImpl(this._dataSource);

  final GoogleSignInDataSource _dataSource;

  @override
  Future<(String accessToken, String? refreshToken)> signIn() async {
    final tokens = await _dataSource.signIn();

    return (tokens.accessToken, tokens.refreshToken);
  }
}

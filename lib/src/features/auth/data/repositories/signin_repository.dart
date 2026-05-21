import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';

class SignInRepository {
  SignInRepository(this.ref);

  Future<(String accessToken, String? refreshToken)> signIn(
    String userName,
    String password,
  ) async {
    final response = await _restClient.signIn(
      request: SignInRequest(username: userName, password: password),
    );

    return (response.accessToken, response.refreshToken);
  }

  final Ref ref;

  Future<void> signOut() async {}

  RestClient get _restClient => ref.read(restClientProvider());
}

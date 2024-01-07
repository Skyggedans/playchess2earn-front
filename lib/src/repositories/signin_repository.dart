import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class SignInRepository {
  SignInRepository(this.ref);

  Future<(String accessToken, String? refreshToken)> signIn(
      String userName, String password) async {
    final response = await _restClient.signIn(
      request: SignInRequest(
        username: userName,
        password: password,
      ),
    );

    return (response.accessToken, response.refreshToken);
  }

  final Ref ref;

  Future<void> signOut() async {}

  RestClient get _restClient => ref.read(restClientProvider(authorized: false));
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class SignInRepository {
  SignInRepository(this.ref);

  final Ref ref;

  RestClient get _restClient => ref.read(restClientProvider(authorized: false));

  RestClient get _restClientAuth =>
      ref.read(restClientProvider(authorized: true));

  Future<AuthTokens> signIn(String userName, String password) async {
    final response = await _restClient.signIn(
      request: SignInRequest(
        username: userName,
        password: password,
      ),
    );

    return AuthTokens(
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
    );
  }

  Future<void> signOut() async {
    await _restClientAuth.signOut();
  }
}

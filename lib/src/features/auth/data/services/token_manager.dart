import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';

mixin TokenManager {
  Ref get ref;

  Future<void> persistTokens(String accessToken, {String? refreshToken}) async {
    await _accessTokenController.persistTokens(
      accessToken,
      refreshToken: refreshToken,
    );
  }

  Future<void> clearTokens() async {
    await _accessTokenController.clearTokens();
  }

  AccessTokenState get _accessTokenController =>
      ref.read(accessTokenStateProvider.notifier);
}

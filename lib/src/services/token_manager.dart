import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/providers/providers.dart';

mixin TokenManager {
  Ref get ref;

  Future<void> persistTokens(AuthTokens tokens) async {
    await _accessTokenController.persistTokens(tokens);
  }

  Future<void> clearTokens() async {
    await _accessTokenController.clearTokens();
  }

  AccessTokenState get _accessTokenController =>
      ref.read(accessTokenStateProvider.notifier);
}

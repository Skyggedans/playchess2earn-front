import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/data/services/auth_provider_service.dart';
import 'package:playchess2earn/src/features/auth/data/services/token_manager.dart';

class GoogleSignInService with TokenManager implements AuthProviderService {
  GoogleSignInService(this.ref);

  @override
  final Ref ref;

  @override
  Future<void> signIn() async {
    try {
      final tokens = await _googleSignInRepo.signIn();

      await persistTokens(tokens.$1, refreshToken: tokens.$2);
    } catch (error) {
      await clearTokens();

      rethrow;
    }
  }

  GoogleSignInRepository get _googleSignInRepo =>
      ref.read(googleSignInRepositoryProvider);
}

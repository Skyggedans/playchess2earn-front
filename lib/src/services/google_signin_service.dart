import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:playchess2earn/src/services/services.dart';

class GoogleSignInService with TokenManager implements AuthProviderService {
  GoogleSignInService(this.ref);

  @override
  final Ref ref;

  static final _log = Logger('GoogleSignInService');

  @override
  Future<void> signIn() async {
    try {
      final tokens = await _googleSignInRepo.signIn();

      await persistTokens(
        tokens.$1,
        refreshToken: tokens.$2,
      );
    } catch (error) {
      _log.warning('Unable to sign in to Google: $error');
      await clearTokens();

      rethrow;
    }
  }

  GoogleSignInRepository get _googleSignInRepo =>
      ref.read(googleSignInRepositoryProvider);
}

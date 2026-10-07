import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

/// Signs this device out (EG-538).
///
/// The tokens go first, whatever happens next: a tab closed mid-call, or a
/// device offline, has forgotten them all the same. Then the server is told,
/// so that it ends their session and a copy of them stops working too. That
/// call is best effort — a sign-out never waits on it, and never fails on it.
///
/// Forgetting first also quiets the device's own socket: the server closes it
/// with `SESSION_REVOKED`, and the refresh that answer starts finds no token to
/// try.
class SignOutUseCase {
  const SignOutUseCase({
    required this._signInRepository,
    required this._tokenRepository,
  });

  final SignInRepository _signInRepository;
  final TokenRepository _tokenRepository;

  Future<void> call() async {
    final accessToken = await _tokenRepository.accessToken;
    final refreshToken = await _tokenRepository.refreshToken;

    await _tokenRepository.clearAllTokens();

    if (accessToken == null && refreshToken == null) return;

    try {
      await _signInRepository.signOut(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    } catch (_) {
      // Best effort: offline, refused or timed out, the device is signed out.
    }
  }
}

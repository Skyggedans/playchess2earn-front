import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/strength_level.dart';

/// The onboarding wizard's backend operations. The lichess link runs a browser
/// OAuth round-trip internally; chess.com is a start/verify poll pair.
abstract interface class OnboardingRepository {
  Future<OnboardingState> getState();

  Future<LinkedAccount> linkLichess();

  Future<ChessComChallenge> startChessComLink(String username);

  Future<ChessComVerifyResult> verifyChessComLink();

  Future<OnboardingState> complete({
    StrengthLevel? level,
    required bool recordCamera,
    required bool recordScreen,
  });
}

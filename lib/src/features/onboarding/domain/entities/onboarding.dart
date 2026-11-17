import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/link_platform.dart';

part 'onboarding.freezed.dart';

/// A verified external account, with its raw per-speed ratings (for the badge)
/// and the server-computed seed preview ("blitz 1742 → you'll start at 1700").
@Freezed(toJson: false, fromJson: false)
abstract class LinkedAccount with _$LinkedAccount {
  const factory LinkedAccount({
    required LinkPlatform platform,
    required String username,
    required bool verified,
    int? bullet,
    int? blitz,
    int? rapid,
    int? classical,
    int? seedPreview,
    String? seedSpeed,
  }) = _LinkedAccount;
}

/// The onboarding status for the signed-in user.
@Freezed(toJson: false, fromJson: false)
abstract class OnboardingState with _$OnboardingState {
  const factory OnboardingState({
    required bool completed,
    required List<LinkedAccount> links,

    /// The platform's cut of a decisive staked game, in basis points — what
    /// the money step's worked example is computed from. Null when the server
    /// did not send it.
    int? settlementRakeBps,
  }) = _OnboardingState;
}

/// The chess.com profile-code challenge to display while the player pastes the
/// token into their profile.
@Freezed(toJson: false, fromJson: false)
abstract class ChessComChallenge with _$ChessComChallenge {
  const factory ChessComChallenge({
    required String username,
    required String token,
    required String instructions,
  }) = _ChessComChallenge;
}

/// The outcome of a chess.com verify poll: verified, with the linked account
/// once it succeeds.
@Freezed(toJson: false, fromJson: false)
abstract class ChessComVerifyResult with _$ChessComVerifyResult {
  const factory ChessComVerifyResult({
    required bool verified,
    LinkedAccount? account,
  }) = _ChessComVerifyResult;
}

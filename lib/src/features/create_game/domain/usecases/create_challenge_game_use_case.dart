import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// Submits a challenge draft aimed directly at one player. Persistence is the
/// same lobby port the public form uses, but the game is stamped as a
/// challenge: the backend skips the public lobby and notifies the challenged
/// player instead; the game starts only when they accept.
class CreateChallengeGameUseCase {
  const CreateChallengeGameUseCase({required this._createGame});

  final Future<Game> Function(Game, {bool? screenCapable}) _createGame;

  /// Stamps [draft] as a challenge to [nickname], submits it and returns the
  /// created entity. [screenCapable] is the challenger's declaration for a
  /// recorded game and passes through unchanged; null declares nothing.
  Future<Game> call(
    Game draft, {
    required String nickname,
    bool? screenCapable,
  }) => _createGame(
    draft.copyWith(type: .challenge, nicknameToChallenge: nickname),
    screenCapable: screenCapable,
  );
}

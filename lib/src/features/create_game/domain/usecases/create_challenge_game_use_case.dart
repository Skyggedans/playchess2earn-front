import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// Submits a challenge draft aimed directly at one player. Persistence is the
/// same lobby port the public form uses, but the game is stamped as a
/// challenge: the backend skips the public lobby and notifies the challenged
/// player instead; the game starts only when they accept.
class CreateChallengeGameUseCase {
  const CreateChallengeGameUseCase({required this._createGame});

  final Future<Game> Function(Game) _createGame;

  /// Stamps [draft] as a challenge to [nickname], submits it and returns the
  /// created entity.
  Future<Game> call(Game draft, {required String nickname}) => _createGame(
    draft.copyWith(type: .challenge, nicknameToChallenge: nickname),
  );
}

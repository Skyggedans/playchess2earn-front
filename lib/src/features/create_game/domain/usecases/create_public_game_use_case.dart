import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// Submits a finished create-game draft. The form always produces a public
/// game; persistence is a port — the lobby provides it (the created game
/// enters the lobby's waiting list).
class CreatePublicGameUseCase {
  const CreatePublicGameUseCase({required this._createGame});

  final Future<Game> Function(Game, {bool? screenCapable}) _createGame;

  /// Stamps [draft] as a public game, submits it and returns the created
  /// entity. [screenCapable] is the creator's declaration for a recorded game
  /// and passes through unchanged; null declares nothing.
  Future<Game> call(Game draft, {bool? screenCapable}) =>
      _createGame(draft.copyWith(type: .public), screenCapable: screenCapable);
}

import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';

/// The sounds a board makes.
enum GameSound {
  /// A piece set down.
  move,

  /// A piece taken.
  capture,

  /// A move that gives check.
  check,

  /// The game is over.
  end,

  /// One of the last seconds of the player's own clock.
  tick,
}

/// Plays a board's sounds. An interface so the board can be tested without an
/// audio device, and so a platform that has none can be given silence.
abstract interface class GameSoundPlayer {
  Future<void> play(GameSound sound);
}

/// The sound for the board going from [previous] to [next], or null when the
/// change is not one a board makes a sound for.
///
/// Nothing for the first state a page receives: a game opened in the middle
/// has not just had its twentieth move played. Nothing when the list grew by
/// more than one ply either, which is a snapshot catching the page up, and
/// nothing for a list that shrank, which is a takeback.
GameSound? gameSoundFor({
  required GameState? previous,
  required GameState next,
}) {
  if (previous == null) return null;

  final wasFinished = previous.status?.isFinished ?? false;
  final isFinished = next.status?.isFinished ?? false;

  if (isFinished && !wasFinished) return .end;

  if (next.history.length != previous.history.length + 1) return null;

  final san = next.history.last.san ?? '';

  if (san.contains('+') || san.contains('#')) return .check;

  if (san.contains('x')) return .capture;

  return .move;
}

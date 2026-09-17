import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

extension GameStateSeriesScore on GameState {
  /// The series score as the board shows it, `2 – 1`. A score no frame has
  /// carried yet reads as nil–nil rather than as nothing.
  String get seriesScore =>
      '${whitePlayerScore ?? 0} – ${blackPlayerScore ?? 0}';
}

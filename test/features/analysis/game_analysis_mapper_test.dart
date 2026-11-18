import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/analysis/data/mappers/game_analysis_mapper.dart';
import 'package:playchess2earn/src/features/analysis/data/models/game_analysis_model.dart';

GameAnalysisModel _model(Map<String, Object?> move) =>
    GameAnalysisModel.fromJson({
      'status': 'READY',
      'moves': [move],
    });

/// The engine's line travels from the wire to the move (EG-773).
void main() {
  test("a move's line reaches the entity in the engine's order", () {
    final analysis = gameAnalysisModelToGameAnalysis(
      _model({
        'ply': 2,
        'side': 'black',
        'bestMove': 'e7e5',
        'pv': ['e7e5', 'g1f3', 'b8c6'],
      }),
    );

    expect(analysis.moves.single.pv, ['e7e5', 'g1f3', 'b8c6']);
  });

  test('a server that sends no line leaves the move without one', () {
    final analysis = gameAnalysisModelToGameAnalysis(
      _model({'ply': 2, 'side': 'black', 'bestMove': 'e7e5'}),
    );

    expect(analysis.moves.single.pv, isNull);
  });
}

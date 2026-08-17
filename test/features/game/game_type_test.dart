import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_type.dart';
import 'package:playchess2earn/src/features/lobby/data/mappers/lobby_mapper.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

/// An arena pairing is a game of type TOURNAMENT.
///
/// That value was missing from both client enums, so `ty: "TOURNAMENT"` threw
/// inside the lobby model's decode. The game-state feed decodes the lobby, so
/// the feed never emitted and the page held on its spinner — no tournament game
/// could be opened in the app at all.
void main() {
  group('game type', () {
    test('the wire value for an arena pairing decodes', () {
      expect(GameModelType.values.map((e) => e.name), contains('TOURNAMENT'));
    });

    test('every wire type maps to a domain type and back', () {
      for (final model in GameModelType.values) {
        final domain = gameModelTypeToGameType(model);

        expect(
          gameTypeToGameModelType(domain),
          model,
          reason: 'round trip for ${model.name}',
        );
      }
    });

    test('the two enums stay the same size', () {
      // A value added on one side only is exactly how TOURNAMENT went missing.
      expect(GameModelType.values.length, GameType.values.length);
    });

    test('a tournament game is distinct from a public one', () {
      // If these collided, an arena board would be treated as a lobby game —
      // which is where the rated/staked rules differ.
      expect(
        gameModelTypeToGameType(GameModelType.TOURNAMENT),
        GameType.tournament,
      );
      expect(
        gameModelTypeToGameType(GameModelType.TOURNAMENT),
        isNot(GameType.public),
      );
    });
  });
}

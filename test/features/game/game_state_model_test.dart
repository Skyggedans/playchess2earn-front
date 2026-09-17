import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';

/// The wire's status set is the server's to grow; a value this build does
/// not know must not cost the frame it came on.
void main() {
  test('a rematch offer status is known', () {
    final model = StompGameStateModel.fromJson({
      'id': 'g1',
      's': 'OFFER_REMATCH',
    });

    expect(model.status, GameStateModelStatus.OFFER_REMATCH);
  });

  test('a status this build does not know reads as none', () {
    final model = StompGameStateModel.fromJson({
      'id': 'g1',
      's': 'SOMETHING_NEW',
      'rn': 2,
    });

    expect(model.status, isNull);
    expect(model.currentRoundNumber, 2);
  });
}

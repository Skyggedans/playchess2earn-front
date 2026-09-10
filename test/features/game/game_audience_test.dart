import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/data/mappers/spectator_mapper.dart';
import 'package:playchess2earn/src/features/game/data/models/spectator.dart';

void main() {
  group('the audience frame', () {
    test('reads the envelope, guests and all', () {
      final audience = GameAudienceModel.fromAny({
        'vw': 12,
        'sp': [
          {'id': 2, 'n': 'qwerty56', 'ra': 1269},
        ],
      });

      // The whole point: nine of these twelve have no account, and the named
      // list structurally cannot hold them.
      expect(audience.viewers, 12);
      expect(audience.spectators, hasLength(1));
    });

    test('reads the bare list an older server sends', () {
      // The two halves deploy separately, so the client has to survive a server
      // that has not been updated yet.
      final audience = GameAudienceModel.fromAny([
        {'id': 2, 'n': 'qwerty56', 'ra': 1269},
        {'id': 3, 'n': 'winged004', 'ra': 1486},
      ]);

      // It counted nobody it could not name, so the list's own length is the
      // closest honest answer available from it.
      expect(audience.viewers, 2);
      expect(audience.spectators, hasLength(2));
    });

    test('an empty board is empty rather than absent', () {
      expect(GameAudienceModel.fromAny(const []).viewers, 0);
      expect(GameAudienceModel.fromAny({'vw': 0}).spectators, isEmpty);
    });

    test('the entity carries both numbers across the mapper', () {
      final audience = gameAudienceModelToEntity(
        GameAudienceModel.fromAny({
          'vw': 7,
          'sp': [
            {'id': 2, 'n': 'qwerty56', 'ra': 1269},
          ],
        }),
      );

      expect(audience.viewers, 7);
      expect(audience.spectators.single.nickname, 'qwerty56');
    });
  });

  group('the spectators panel', () {
    test('an audience of guests is not the same as no audience', () {
      // The count includes guests and the named list structurally cannot, so
      // "1 watching" over "nobody is watching" is a contradiction the panel has
      // to resolve out loud rather than leave on screen.
      final guestsOnly = GameAudienceModel.fromAny({'vw': 3, 'sp': []});
      final nobody = GameAudienceModel.fromAny({'vw': 0, 'sp': []});

      expect(guestsOnly.viewers > 0 && guestsOnly.spectators.isEmpty, isTrue);
      expect(nobody.viewers > 0, isFalse);
    });
  });
}

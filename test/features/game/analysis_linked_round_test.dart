import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';

const _gameId = 'g1';

/// A three-round match, as the game page first sees it.
GameState _match({GameStatus status = .resigned}) => GameState(
  receivedAt: DateTime(2026, 10, 2),
  id: _gameId,
  status: status,
  currentRoundNumber: 3,
);

/// A link to one round of a series — `/<id>?round=n`, from a row of the
/// profile's history (EG-490) — opens the post-game analysis on that round.
///
/// The cursor's half: whether a round may be opened at all. That the page asks
/// once, and in time, is test/app/router/game_route_round_test.dart.
void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);

    // Held the way the page holds it: nothing else watches the cursor until
    // the analysis is drawn.
    container.listen(analysisCursorProvider(_gameId), (_, _) {});
  });

  AnalysisCursor cursor() =>
      container.read(analysisCursorProvider(_gameId).notifier);

  int? round() => container.read(analysisCursorProvider(_gameId)).round;

  test('round 1 of a finished three-round match opens on round 1', () {
    cursor().openLinkedRound(1, _match());

    expect(round(), 1);
  });

  test('without a link the analysis still falls back to the last round', () {
    // Null is what every consumer resolves to the current round.
    expect(round(), isNull);
  });

  test('a link to a live game changes nothing', () {
    cursor().openLinkedRound(1, _match(status: .inProgress));

    expect(round(), isNull);
  });

  for (final number in [0, -1, 4]) {
    test('round $number, which the match never had, is ignored', () {
      cursor().openLinkedRound(number, _match());

      expect(round(), isNull);
    });
  }

  test('a round already picked by hand outranks the link', () {
    cursor()
      ..selectRound(2)
      ..openLinkedRound(1, _match());

    expect(round(), 2);
  });
}

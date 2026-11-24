import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';

/// The form opens on a clock with no increment — 3+0, not 3+2 (EG-826). A
/// player's own choice stands; only the out-of-the-box default changes.
void main() {
  ProviderContainer container({required bool isRealMoneyAllowed}) {
    final container = ProviderContainer(
      overrides: [
        isRealMoneyAllowedProvider.overrideWithValue(isRealMoneyAllowed),
      ],
    );

    addTearDown(container.dispose);

    return container;
  }

  test('the smart defaults carry a three-minute clock with no increment', () {
    final draft = Game.smartDefaults();

    expect(draft.timeLimit, GameTimeLimit.limited);
    expect(draft.time, const Duration(minutes: 3));
    expect(draft.timeIncrement, Duration.zero);
  });

  for (final isRealMoneyAllowed in [true, false]) {
    test('a fresh draft opens on 3+0 '
        '(real money ${isRealMoneyAllowed ? 'allowed' : 'not allowed'})', () {
      final draft = container(
        isRealMoneyAllowed: isRealMoneyAllowed,
      ).read(newGameDraftProvider);

      expect(draft.time, const Duration(minutes: 3));
      expect(draft.timeIncrement, Duration.zero);
    });
  }

  test('an increment the player chose stays until the draft is reset', () {
    final scope = container(isRealMoneyAllowed: true);
    final notifier = scope.read(newGameDraftProvider.notifier);

    notifier.update(
      scope
          .read(newGameDraftProvider)
          .copyWith(timeIncrement: const Duration(seconds: 2)),
    );

    expect(
      scope.read(newGameDraftProvider).timeIncrement,
      const Duration(seconds: 2),
    );

    notifier.reset();

    expect(scope.read(newGameDraftProvider).timeIncrement, Duration.zero);
  });
}

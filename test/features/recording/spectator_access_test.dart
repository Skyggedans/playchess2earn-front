import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/spectator_access.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/spectator_access_repository.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The player's "Spectators can see me" default, switchable mid-test the way
/// settings that load, or reload after a failed save, switch it.
class _Default extends Notifier<bool> {
  _Default(this._initial);

  final bool _initial;

  @override
  bool build() => _initial;

  void switchTo({required bool isShown}) => state = isShown;
}

/// This device's stored choice, answered when the test says: the read a flip
/// in the first tick races.
class _HeldRepository implements SpectatorAccessRepository {
  _HeldRepository(this._answer);

  final Completer<bool?> _answer;

  @override
  Future<bool?> read(String gameId) => _answer.future;

  @override
  Future<void> write(String gameId, {required bool isVisible}) async {}
}

/// A player's app on this device, whose settings default for a new game is
/// [isShownByDefault], over this device's stored choice unless [repository]
/// holds it.
ProviderContainer _app({
  bool isShownByDefault = false,
  SpectatorAccessRepository? repository,
}) {
  final container = ProviderContainer(
    overrides: [
      isShownToSpectatorsByDefaultProvider.overrideWithValue(isShownByDefault),
      if (repository != null)
        spectatorAccessRepositoryProvider.overrideWithValue(repository),
    ],
  );

  addTearDown(container.dispose);

  return container;
}

/// Watches whether spectators may see the player in [gameId] for the rest of
/// the test, as the game's room watches it, and gives the stored choice its
/// tick to land.
Future<bool> _settled(ProviderContainer container, String gameId) async {
  container.listen(spectatorAccessProvider(gameId), (_, _) {});
  await pumpEventQueue();

  return container.read(spectatorAccessProvider(gameId));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a game starts from the settings default', () async {
    final container = _app(isShownByDefault: true);

    // At once: the room asks for it before anything stored has been read.
    expect(container.read(spectatorAccessProvider('g1')), isTrue);
    expect(await _settled(container, 'g1'), isTrue);
  });

  test(
    'until the default is known nobody but the opponent sees the player',
    () async {
      final container = _app();

      expect(container.read(spectatorAccessProvider('g1')), isFalse);
      expect(await _settled(container, 'g1'), isFalse);
    },
  );

  test('a choice made in the game survives a reload', () async {
    final before = _app();

    await _settled(before, 'g1');
    before.read(spectatorAccessProvider('g1').notifier).set(isVisible: true);

    expect(before.read(spectatorAccessProvider('g1')), isTrue);

    await pumpEventQueue();

    // The page reloaded mid-game: a new app over the same device.
    expect(await _settled(_app(), 'g1'), isTrue);
  });

  test('a choice made for another game does not carry over', () async {
    final earlier = _app();

    await _settled(earlier, 'g1');
    earlier.read(spectatorAccessProvider('g1').notifier).set(isVisible: true);
    await pumpEventQueue();

    expect(await _settled(_app(), 'g2'), isFalse);
  });

  test('a flip made before the stored choice is read stands', () async {
    final stored = Completer<bool?>();
    final container = _app(repository: _HeldRepository(stored));

    container.listen(spectatorAccessProvider('g1'), (_, _) {});

    // In the first tick, while the stored "hidden" is still being read.
    container.read(spectatorAccessProvider('g1').notifier).set(isVisible: true);
    stored.complete(false);
    await pumpEventQueue();

    expect(container.read(spectatorAccessProvider('g1')), isTrue);
  });

  test(
    'a choice stored for this game outlasts a default that changes after it, without showing the player in between',
    () async {
      SharedPreferences.setMockInitialValues({
        'recording.spectatorAccess': 'g1:0',
      });

      final defaultProvider = NotifierProvider<_Default, bool>(
        () => _Default(false),
      );

      final container = ProviderContainer(
        overrides: [
          isShownToSpectatorsByDefaultProvider.overrideWith(
            (ref) => ref.watch(defaultProvider),
          ),
        ],
      );

      addTearDown(container.dispose);

      expect(await _settled(container, 'g1'), isFalse);

      final seen = <bool>[];

      container.listen(
        spectatorAccessProvider('g1'),
        (_, isVisible) => seen.add(isVisible),
      );

      // A streamer's settings arrive mid-game: their default shows them, and
      // this game they chose to be hidden. Not even for the tick a second
      // read would take may the room let spectators in.
      container.read(defaultProvider.notifier).switchTo(isShown: true);
      await pumpEventQueue();

      expect(container.read(spectatorAccessProvider('g1')), isFalse);
      expect(seen, isNot(contains(true)));
    },
  );
}

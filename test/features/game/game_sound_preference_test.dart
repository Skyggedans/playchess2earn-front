import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/game_sound_controller.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_sound_local_datasource.dart';
import 'package:playchess2earn/src/features/game/data/sounds/game_sound_output.dart';
import 'package:playchess2earn/src/features/game/data/sounds/preferred_game_sound_player.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound_preference.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What reached the speaker: each file with the volume it was played at.
class _Speaker implements GameSoundOutput {
  final played = <(String, double)>[];

  @override
  Future<void> play(String asset, {required double volume}) async =>
      played.add((asset, volume));
}

/// The board's sound sets (EG-801): a set and a volume chosen in Settings →
/// Game and kept on this device, and a player that plays that set's file at
/// that volume — or nothing at all for Off.
void main() {
  group('GameSoundLocalDataSource', () {
    test(
      'nothing stored reads as the minimal set at full volume, the owner\'s pick',
      () async {
        SharedPreferences.setMockInitialValues({});

        expect(
          await const GameSoundLocalDataSource().read(),
          const GameSoundPreference(),
        );
        expect(const GameSoundPreference().soundSet, GameSoundSet.minimal);
        expect(const GameSoundPreference().volume, 1.0);
      },
    );

    test('a stored set and volume come back', () async {
      SharedPreferences.setMockInitialValues({});

      await const GameSoundLocalDataSource().write(
        const GameSoundPreference(soundSet: .wood, volume: 0.4),
      );

      expect(
        await const GameSoundLocalDataSource().read(),
        const GameSoundPreference(soundSet: .wood, volume: 0.4),
      );
    });

    test(
      'a value no build wrote falls back, a volume is kept in 0–1',
      () async {
        SharedPreferences.setMockInitialValues({
          'game_sound_set': 'kazoo',
          'game_sound_volume': 3.5,
        });

        expect(
          await const GameSoundLocalDataSource().read(),
          const GameSoundPreference(soundSet: .minimal, volume: 1.0),
        );
      },
    );
  });

  test(
    'the controller takes up the stored choice and keeps a change',
    () async {
      SharedPreferences.setMockInitialValues({
        'game_sound_set': 'wood',
        'game_sound_volume': 0.25,
      });

      final container = ProviderContainer();

      addTearDown(container.dispose);

      expect(
        container.read(gameSoundControllerProvider).soundSet,
        GameSoundSet.minimal,
      );

      await pumpEventQueue();

      expect(
        container.read(gameSoundControllerProvider),
        const GameSoundPreference(soundSet: .wood, volume: 0.25),
      );

      container.read(gameSoundControllerProvider.notifier)
        ..selectSet(.off)
        ..setVolume(0.6);

      await pumpEventQueue();

      expect(
        await const GameSoundLocalDataSource().read(),
        const GameSoundPreference(soundSet: .off, volume: 0.6),
      );
    },
  );

  group('PreferredGameSoundPlayer', () {
    test("plays the chosen set's file at the chosen volume", () async {
      final speaker = _Speaker();
      var preference = const GameSoundPreference(soundSet: .wood, volume: 0.4);

      final player = PreferredGameSoundPlayer(
        output: speaker,
        preference: () => preference,
      );

      await player.play(.move);

      preference = const GameSoundPreference(soundSet: .minimal, volume: 0.8);

      await player.play(.capture);

      preference = const GameSoundPreference(soundSet: .classic);

      await player.play(.check);

      expect(speaker.played, [
        ('sounds/wood/move.wav', 0.4),
        ('sounds/minimal/capture.wav', 0.8),
        ('sounds/classic/check.wav', 1.0),
      ]);
    });

    test('Off plays nothing, and neither does a volume of zero', () async {
      final speaker = _Speaker();
      var preference = const GameSoundPreference(soundSet: .off);

      final player = PreferredGameSoundPlayer(
        output: speaker,
        preference: () => preference,
      );

      await GameSound.values.map(player.play).wait;

      preference = const GameSoundPreference(soundSet: .wood, volume: 0);

      await GameSound.values.map(player.play).wait;

      expect(speaker.played, isEmpty);
    });

    test('every sound of every set is a file in the bundle', () {
      final sets = GameSoundSet.values.where((set) => set != .off);

      for (final set in sets) {
        for (final sound in GameSound.values) {
          final asset = gameSoundAsset(set, sound);

          expect(asset, isNotNull);
          expect(File('assets/$asset').existsSync(), isTrue, reason: asset);
        }
      }
    });
  });
}

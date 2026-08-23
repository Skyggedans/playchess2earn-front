import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/watch/data/datasources/watch_tweaks_local_datasource.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_tweaks.dart';
import 'package:playchess2earn/src/features/watch/domain/enums/watch_accent.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _source = WatchTweaksLocalDataSource();

void main() {
  group('WatchTweaksLocalDataSource', () {
    test('an untouched device gets the compact hub the mockup ships', () async {
      SharedPreferences.setMockInitialValues({});

      final tweaks = await _source.read();

      expect(tweaks.density, LiveCardDensity.grid);
      expect(tweaks.hasFeatured, isTrue);
      expect(tweaks.hasRail, isTrue);
      expect(tweaks.accent, WatchAccent.gold);
    });

    test('a layout survives a reload', () async {
      SharedPreferences.setMockInitialValues({});

      const chosen = WatchTweaks(
        density: LiveCardDensity.feed,
        hasFeatured: false,
        hasRail: false,
        accent: WatchAccent.pink,
      );

      await _source.write(chosen);

      expect(await _source.read(), chosen);
    });

    test(
      'a value written by an older build falls back, it does not throw',
      () async {
        SharedPreferences.setMockInitialValues({
          'watch_tweaks': jsonEncode({'density': 'roomy', 'accent': 'teal'}),
        });

        final tweaks = await _source.read();

        expect(tweaks.density, LiveCardDensity.grid);
        expect(tweaks.accent, WatchAccent.gold);
        expect(tweaks.hasFeatured, isTrue);
      },
    );

    test('nonsense in the key is not a broken page', () async {
      SharedPreferences.setMockInitialValues({'watch_tweaks': 'not json'});

      expect(await _source.read(), const WatchTweaks());
    });
  });
}

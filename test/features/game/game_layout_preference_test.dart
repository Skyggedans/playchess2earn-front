import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/game_layout_controller.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_layout_local_datasource.dart';
import 'package:playchess2earn/src/features/game/domain/enums/compact_game_layout.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/game_layout_setting.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _t = AppLocale.en.buildSync().settings.game;

void main() {
  group('resolveCompactLayout', () {
    test('Auto seats the players around the board on every tier', () {
      // A tablet's stacked header came to five rows over the board (EG-799).
      expect(
        resolveCompactLayout(.auto, isPhone: true),
        CompactGameLayout.split,
      );
      expect(
        resolveCompactLayout(.auto, isPhone: false),
        CompactGameLayout.split,
      );
    });

    test('a choice applies on both tiers', () {
      for (final isPhone in [true, false]) {
        expect(
          resolveCompactLayout(.stacked, isPhone: isPhone),
          CompactGameLayout.stacked,
        );
        expect(
          resolveCompactLayout(.split, isPhone: isPhone),
          CompactGameLayout.split,
        );
      }
    });
  });

  group('GameLayoutLocalDataSource', () {
    test('nothing stored reads as Auto', () async {
      SharedPreferences.setMockInitialValues({});

      expect(
        await const GameLayoutLocalDataSource().read(),
        CompactGameLayout.auto,
      );
    });

    test('a stored choice comes back', () async {
      SharedPreferences.setMockInitialValues({});

      await const GameLayoutLocalDataSource().write(.stacked);

      expect(
        await const GameLayoutLocalDataSource().read(),
        CompactGameLayout.stacked,
      );
    });

    test('a value no build wrote falls back to Auto', () async {
      SharedPreferences.setMockInitialValues({'game_layout': 'diagonal'});

      expect(
        await const GameLayoutLocalDataSource().read(),
        CompactGameLayout.auto,
      );
    });
  });

  test(
    'the controller starts on Auto and takes up the stored choice',
    () async {
      SharedPreferences.setMockInitialValues({'game_layout': 'split'});

      final container = ProviderContainer();

      addTearDown(container.dispose);

      expect(
        container.read(gameLayoutControllerProvider),
        CompactGameLayout.auto,
      );

      await Future<void>.delayed(Duration.zero);

      expect(
        container.read(gameLayoutControllerProvider),
        CompactGameLayout.split,
      );
    },
  );

  testWidgets('Settings sets the layout and remembers it', (tester) async {
    SharedPreferences.setMockInitialValues({});

    final container = ProviderContainer();

    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            home: const Scaffold(body: GameLayoutSetting()),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text(_t.layoutStacked));
    await tester.pump();

    expect(
      container.read(gameLayoutControllerProvider),
      CompactGameLayout.stacked,
    );

    final stored = await tester.runAsync(
      () => const GameLayoutLocalDataSource().read(),
    );

    expect(stored, CompactGameLayout.stacked);
  });
}

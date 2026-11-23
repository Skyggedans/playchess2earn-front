import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/integration/sounds.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/game_sound_setting.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _t = AppLocale.en.buildSync().settings.game;

class _Heard implements GameSoundPlayer {
  final sounds = <GameSound>[];

  @override
  Future<void> play(GameSound sound) async => sounds.add(sound);
}

Future<(ProviderContainer, _Heard)> _pump(
  WidgetTester tester, {
  Size size = const Size(900, 600),
}) async {
  final heard = _Heard();

  final container = ProviderContainer(
    overrides: [gameSoundPlayerProvider.overrideWithValue(heard)],
  );

  addTearDown(container.dispose);

  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            body: SingleChildScrollView(child: GameSoundSetting()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return (container, heard);
}

/// Settings → Game → Sounds (EG-801): the set, the volume and a preview.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('offers every set, a volume slider and a preview', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text(_t.sounds), findsOneWidget);
    expect(find.text(_t.soundsClassic), findsOneWidget);
    expect(find.text(_t.soundsWood), findsOneWidget);
    expect(find.text(_t.soundsMinimal), findsOneWidget);
    expect(find.text(_t.soundsOff), findsOneWidget);
    expect(find.text(_t.soundsVolume), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.text(_t.soundsPreview), findsOneWidget);

    // Classic at full volume until the owner picks another default.
    expect(tester.widget<Slider>(find.byType(Slider)).value, 1.0);
  });

  testWidgets('a set picked is kept on this device', (tester) async {
    final (container, _) = await _pump(tester);

    await tester.tap(find.text(_t.soundsWood));
    await tester.pumpAndSettle();

    expect(
      container.read(gameSoundControllerProvider).soundSet,
      GameSoundSet.wood,
    );

    final prefs = await SharedPreferences.getInstance();

    expect(prefs.getString('game_sound_set'), 'wood');
  });

  testWidgets('the slider sets the volume', (tester) async {
    final (container, _) = await _pump(tester);

    // The left end of the track is silence.
    final slider = tester.getRect(find.byType(Slider));

    await tester.tapAt(Offset(slider.left + 2, slider.center.dy));
    await tester.pumpAndSettle();

    expect(container.read(gameSoundControllerProvider).volume, lessThan(0.1));
  });

  testWidgets('the preview plays a move, then a capture', (tester) async {
    final (_, heard) = await _pump(tester);

    await tester.tap(find.text(_t.soundsPreview));
    await tester.pump();
    await tester.tap(find.text(_t.soundsPreview));
    await tester.pump();

    expect(heard.sounds, [GameSound.move, GameSound.capture]);
  });

  testWidgets('with Off there is nothing to preview', (tester) async {
    final (_, heard) = await _pump(tester);

    await tester.tap(find.text(_t.soundsOff));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_t.soundsPreview), warnIfMissed: false);
    await tester.pump();

    expect(heard.sounds, isEmpty);
  });

  testWidgets('fits a phone: the set, the volume and the preview all show', (
    tester,
  ) async {
    await _pump(tester, size: const Size(360, 800));

    expect(tester.takeException(), isNull);

    // An overflow would have failed the pump; each control is also there to
    // be reached.
    expect(find.text(_t.soundsOff), findsOneWidget);
    expect(find.text(_t.soundsPreview), findsOneWidget);
    expect(tester.getSize(find.byType(Slider)).width, greaterThan(80));
  });
}

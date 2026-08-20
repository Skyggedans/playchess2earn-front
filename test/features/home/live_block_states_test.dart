import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/live_block.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';

Future<void> _pump(
  WidgetTester tester, {
  required Stream<IList<GameState>> live,
}) async {
  tester.view.physicalSize = const Size(1100, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [liveGamesProvider.overrideWith((ref) => live)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: SingleChildScrollView(child: LiveBlock())),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  final live = t.home.live;

  testWidgets('a feed that has not answered yet is not reported as empty', (
    tester,
  ) async {
    // A stream that never emits: the provider has no value and no error.
    await _pump(tester, live: const Stream<IList<GameState>>.empty());

    // The block used to fall back to an empty list, so it announced "no live
    // games" — and counted zero of them — before the first frame arrived.
    expect(find.text(live.empty), findsNothing);
    expect(find.text(live.inProgress(count: 0)), findsNothing);

    expect(find.text(live.loading), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('an answered but empty feed still says there are none', (
    tester,
  ) async {
    await _pump(tester, live: Stream.value(const IListConst<GameState>([])));

    await tester.pump();

    expect(find.text(live.empty), findsOneWidget);
    expect(find.text(live.inProgress(count: 0)), findsOneWidget);
    expect(find.text(live.loading), findsNothing);
  });

  testWidgets('a failed feed says so, and does not claim emptiness', (
    tester,
  ) async {
    await _pump(tester, live: Stream.error(Exception('no socket')));

    await tester.pump();

    expect(find.text(live.loadError), findsOneWidget);
    expect(find.text(live.empty), findsNothing);
    expect(find.text(live.loading), findsNothing);
  });
}

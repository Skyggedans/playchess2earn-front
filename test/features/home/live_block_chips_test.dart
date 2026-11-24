import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/live_block.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';

/// The live block's chips are the variants on the boards right now, each with
/// how many, and never a variant with nothing to show (EG-842).
Future<StreamController<IList<GameState>>> _pump(
  WidgetTester tester,
  List<GameState> games,
) async {
  tester.view.physicalSize = const Size(1100, 1400);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.resetPhysicalSize);

  final feed = StreamController<IList<GameState>>();

  addTearDown(feed.close);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        liveGamesProvider.overrideWith((ref) => feed.stream),
        watchPulseProvider.overrideWith(
          (ref) => const Stream<WatchPulse>.empty(),
        ),
      ],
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

  feed.add(IList(games));

  await tester.pump();
  await tester.pump();

  return feed;
}

GameState _game(String id, GameVariant variant) => GameState(
  id: id,
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  receivedAt: DateTime(2026, 11, 25),
  lobbyGame: Game.defaults().copyWith(variant: variant),
);

/// Every chip's label, left to right.
List<String> _chips(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byType(AppFilterChip),
        matching: find.byType(Text),
      ),
    )
    .map((text) => text.data!)
    .toList();

void main() {
  final all = t.lobby.board.filterAll;
  final variant = t.game.gameVariant;

  testWidgets('only the variants on the boards get a chip, with a count', (
    tester,
  ) async {
    await _pump(tester, [
      _game('a', .atomic),
      _game('b', .classic),
      _game('c', .classic),
      _game('d', .atomic),
      _game('e', .classic),
    ]);

    // In the order every picker lists them: classic before atomic.
    expect(_chips(tester), [
      '$all 5',
      '${variant.classic} 3',
      '${variant.atomic} 2',
    ]);
  });

  testWidgets('a horde game, which the fixed five never offered, gets a chip', (
    tester,
  ) async {
    await _pump(tester, [_game('a', .horde), _game('b', .racingKings)]);

    expect(_chips(tester), [
      '$all 2',
      '${variant.horde} 1',
      '${variant.racingKings} 1',
    ]);

    await tester.tap(find.text('${variant.horde} 1'));
    await tester.pump();

    expect(find.byType(LiveGameCard), findsOneWidget);
  });

  testWidgets('a chosen variant that leaves the boards falls back to All', (
    tester,
  ) async {
    final feed = await _pump(tester, [
      _game('a', .horde),
      _game('b', .classic),
    ]);

    await tester.tap(find.text('${variant.horde} 1'));
    await tester.pump();

    feed.add(IList([_game('b', .classic), _game('c', .classic)]));

    await tester.pump();
    await tester.pump();

    expect(_chips(tester), ['$all 2', '${variant.classic} 2']);

    // The boards are the whole feed again, not an empty Horde filter.
    expect(find.byType(LiveGameCard), findsNWidgets(2));
    expect(
      find.text(t.home.live.emptyFiltered(mode: variant.horde)),
      findsNothing,
    );
  });
}

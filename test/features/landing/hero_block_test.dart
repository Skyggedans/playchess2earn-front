import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/hero_block.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';

import '../../support/pump_at.dart';

final _live = GameState(
  id: 'aaaaaaaa',
  receivedAt: DateTime(2026, 9, 4),
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  whitePlayerNickname: 'angryswan732',
  blackPlayerNickname: 'kingslayer_x',
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    bet: Money.fromNum(10, isoCode: 'USDT'),
  ),
);

/// A feed that has subscribed and not answered yet. It never emits and never
/// closes, so it leaves no timer behind.
Stream<IList<GameState>> _connecting() =>
    Stream.fromFuture(Completer<IList<GameState>>().future);

Future<void> _pump(
  WidgetTester tester,
  Stream<IList<GameState>> Function() feed,
) async {
  await pumpAtArea(
    tester,
    1280,
    HeroBlock(onStart: () {}, onWatch: () {}),
    isScrollable: true,
    scope: (shell) => ProviderScope(
      retry: (_, _) => null,
      overrides: [
        liveGamesProvider.overrideWith((ref) => feed()),
        liveGameStateProvider(
          _live.id!,
        ).overrideWith((ref) => Stream.value(_live)),
      ],
      child: shell,
    ),
  );

  await tester.pump();
}

const _finding = 'Finding a live board…';
const _replayTitle = 'Italian Game · replay';

void main() {
  testWidgets('a feed still connecting keeps the finding-a-board spinner', (
    tester,
  ) async {
    await _pump(tester, _connecting);

    expect(find.text(_finding), findsOneWidget);
    expect(find.text(_replayTitle), findsNothing);
  });

  testWidgets('an empty feed must replay a famous line instead of spinning '
      'forever, and must not pass it off as live', (tester) async {
    await _pump(tester, () => Stream.value(const IListConst<GameState>([])));

    expect(find.text(_finding), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text(_replayTitle), findsOneWidget);
    expect(
      find.text('No game is live right now — a classic opening on loop.'),
      findsOneWidget,
    );
    expect(find.byType(LiveGameCard), findsNothing);
    expect(find.textContaining('Live'), findsNothing);
    expect(find.textContaining('angryswan732'), findsNothing);
  });

  testWidgets('the replay must move on a timer and loop back to the start', (
    tester,
  ) async {
    await _pump(tester, () => Stream.value(const IListConst<GameState>([])));

    expect(find.text('Start'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1600));

    expect(find.text('1. e4'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1600));

    expect(find.text('1… e5'), findsOneWidget);

    // Twelve plies and the start position: thirteen frames bring it home.
    await tester.pump(const Duration(milliseconds: 1600 * 11));

    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('a failed feed must replay the line too', (tester) async {
    await _pump(tester, () => Stream.error(Exception('socket closed')));

    expect(find.text(_finding), findsNothing);
    expect(find.text(_replayTitle), findsOneWidget);
  });

  testWidgets('a live board arriving replaces the replay', (tester) async {
    final feed = StreamController<IList<GameState>>();

    addTearDown(feed.close);

    await _pump(tester, () => feed.stream);

    feed.add(const IListConst<GameState>([]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));

    expect(find.text(_replayTitle), findsOneWidget);

    feed.add([_live].lock);
    await tester.pump();
    await tester.pump();

    expect(find.text(_replayTitle), findsNothing);
    expect(find.byType(LiveGameCard), findsOneWidget);
  });
}

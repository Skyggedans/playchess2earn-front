import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/integration/blocks.dart';

import 'tournament_fixtures.dart';

/// Being paired in an arena takes the player to the board (EG-727).
///
/// The arena pairs the moment a game ends and the first-move clock starts at
/// once, while the only sign of it was a strip on the tournament page. A
/// player reading their last result lost the next three games without seeing
/// a board. The call is listened for above every page, so it reaches them
/// wherever they are.
void main() {
  TournamentUserEvent event(TournamentUserEventKind kind, {String? gameId}) =>
      TournamentUserEvent(
        tournamentId: 'tourney000001',
        kind: kind,
        serverNow: fixtureNow,
        gameId: gameId,
      );

  Future<(StreamController<TournamentUserEvent>, List<String>)> pump(
    WidgetTester tester, {
    required int? userId,
  }) async {
    final events = StreamController<TournamentUserEvent>();
    final called = <String>[];

    // Not awaited: a controller nobody subscribed to, as in the guest's case,
    // never delivers its done event, and a tear-down waiting on it never ends.
    addTearDown(() => unawaited(events.close()));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tournamentUserEventsProvider(7).overrideWith((ref) => events.stream),
        ],
        child: MaterialApp(
          home: ArenaBoardCall(
            userId: userId,
            onPaired: called.add,
            child: const Text('any page'),
          ),
        ),
      ),
    );

    await tester.pump();

    return (events, called);
  }

  testWidgets('a pairing calls the player to that game', (tester) async {
    final (events, called) = await pump(tester, userId: 7);

    events.add(event(.paired, gameId: 'g42'));
    await tester.pump();

    expect(called, ['g42']);
    expect(find.text('any page'), findsOneWidget);
  });

  testWidgets('a rank or a payout is not a call to a board', (tester) async {
    final (events, called) = await pump(tester, userId: 7);

    events.add(event(.rank));
    await tester.pump();
    events.add(event(.paired));
    await tester.pump();

    expect(called, isEmpty);
  });

  testWidgets('a guest is listened for on no channel', (tester) async {
    final (_, called) = await pump(tester, userId: null);

    expect(called, isEmpty);
    expect(find.text('any page'), findsOneWidget);
  });
}

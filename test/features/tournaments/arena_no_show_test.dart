// The test named `GR-…:` here pins a rule of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/pairing_banner_block.dart';

import 'tournament_fixtures.dart';

/// Records who asked to be put back in the pool.
class _Arena implements TournamentsRepository {
  final resumed = <String>[];

  @override
  Future<Tournament> resume(String tournamentId) async {
    resumed.add(tournamentId);

    return tournamentFixture(
      me: meFixture().copyWith(status: TournamentPlayerStatus.registered),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

Future<_Arena> _pump(
  WidgetTester tester, {
  required TournamentPlayerStatus status,
}) async {
  await tester.binding.setSurfaceSize(const Size(900, 600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final arena = _Arena();
  final tournament = tournamentFixture(
    me: meFixture().copyWith(status: status),
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tournamentsRepositoryProvider.overrideWithValue(arena),
        tournamentBoardsProvider(
          tournament.id,
        ).overrideWith((ref) async => const <TournamentBoard>[]),
        tournamentUserEventsProvider(
          7,
        ).overrideWith((ref) => const Stream<TournamentUserEvent>.empty()),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 700,
              child: PairingBannerBlock(tournament: tournament, userId: 7),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();

  return arena;
}

void main() {
  final arena = t.tournaments.arena;

  testWidgets(
    'GR-ROUND-12: a player paused for not showing up is told so and can say they are back',
    (tester) async {
      final repository = await _pump(tester, status: .paused);

      // Not "stand by": nobody is pairing them, and saying so would have them
      // wait for a board that is not coming.
      expect(find.text(arena.pausedTitle), findsOneWidget);
      expect(find.text(arena.pausedSub), findsOneWidget);
      expect(find.text(arena.standBy), findsNothing);

      await tester.tap(find.text(arena.imBack));
      await tester.pump();

      expect(repository.resumed, ['tourney000001']);
    },
  );

  testWidgets('a player in the pool is told to stand by, with no way back to '
      'offer', (tester) async {
    await _pump(tester, status: .registered);

    expect(find.text(arena.standBy), findsOneWidget);
    expect(find.text(arena.imBack), findsNothing);
  });
}

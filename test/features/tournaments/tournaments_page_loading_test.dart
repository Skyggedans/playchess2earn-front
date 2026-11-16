import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/widgets/skeleton_rows.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/top_players_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/pages/tournaments_page.dart';

import '../../support/pump_at.dart';

/// The schedule waits the way every list in the app waits (EG-733): rows of
/// its own rhythm, not a spinner in an empty box that then changes height.
void main() {
  testWidgets('the schedule shows skeleton rows while it loads', (
    tester,
  ) async {
    final pending = Completer<TournamentPage>();

    await pumpAtWidth(
      tester,
      1400,
      const TournamentsPage(),
      height: 2400,
      scope: (shell) => ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) async => null),
          tournamentScheduleProvider.overrideWith(
            (ref, filter) => pending.future,
          ),
          tournamentRecordProvider.overrideWith(
            (ref) async => const TournamentRecord(
              nickname: 'winged004',
              tournaments: 0,
              points: 0,
              wins: 0,
              earned: 0,
              bySpeed: [],
            ),
          ),
          tournamentLeaderboardProvider.overrideWith(
            (ref, speed) async => const <TournamentLeaderRow>[],
          ),
          liveGamesProvider.overrideWith(
            (ref) => Stream.value(const IListConst<GameState>([])),
          ),
          watchPulseProvider.overrideWith(
            (ref) => Stream.value(const WatchPulse()),
          ),
        ],
        child: shell,
      ),
    );

    // The leaders card has a skeleton of its own; this one is the schedule's.
    final schedule = find.byWidgetPredicate(
      (widget) =>
          widget is SkeletonRows &&
          find
              .ancestor(
                of: find.byWidget(widget),
                matching: find.byType(TopPlayersBlock),
              )
              .evaluate()
              .isEmpty,
    );

    expect(schedule, findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.getSize(schedule).height, greaterThan(100));
    expect(tester.takeException(), isNull);
  });
}

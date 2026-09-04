import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/standings_block.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

import 'tournament_fixtures.dart';

/// A row belongs to a player, not to a position.
///
/// The follow heart keeps its pending tap in hook state, which lives in the
/// element — so an unkeyed list hands one player's optimism to whoever the
/// next re-sort puts in that slot. Nothing caught it before because the live
/// merge was forcing every heart empty anyway.
void main() {
  const id = 'tourney000001';

  Future<void> pump(
    WidgetTester tester, {
    required List<TournamentStanding> page,
    required List<TournamentLiveStanding> frame,
  }) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tournamentStandingsProvider(
            id,
            0,
          ).overrideWith((ref) async => standingsPageFixture(items: page)),
          tournamentLiveControllerProvider(
            id,
          ).overrideWith(() => _FrameOnce(liveFrameFixture(standings: frame))),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Scaffold(
              body: StandingsBlock(tournament: tournamentFixture(id: id)),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('each row is keyed by the player standing in it', (tester) async {
    await pump(
      tester,
      page: [
        standingFixture(rank: 1, userId: 7, nickname: 'winged004'),
        standingFixture(rank: 2, userId: 9, nickname: 'kiliwen'),
      ],
      frame: [
        liveRowFixture(rank: 1, userId: 7, nickname: 'winged004'),
        liveRowFixture(rank: 2, userId: 9, nickname: 'kiliwen'),
      ],
    );

    expect(find.byKey(const ValueKey(7)), findsOneWidget);
    expect(find.byKey(const ValueKey(9)), findsOneWidget);
  });

  testWidgets('a followed player keeps their heart through the live merge', (
    tester,
  ) async {
    // Both halves of the fix at once: the merge preserves `isFollowing`, and
    // the key makes sure the heart it draws is on the right row after the
    // frame has reordered the field.
    await pump(
      tester,
      page: [
        standingFixture(rank: 1, userId: 7, nickname: 'winged004'),
        standingFixture(
          rank: 2,
          userId: 9,
          nickname: 'kiliwen',
          isFollowing: true,
        ),
      ],
      frame: [
        liveRowFixture(rank: 1, userId: 9, nickname: 'kiliwen'),
        liveRowFixture(rank: 2, userId: 7, nickname: 'winged004'),
      ],
    );

    final hearts = tester
        .widgetList<FollowHeartButton>(find.byType(FollowHeartButton))
        .toList();

    expect(hearts.where((it) => it.isInitiallyFollowing).length, 1);
    expect(hearts.firstWhere((it) => it.isInitiallyFollowing).userId, 9);
  });
}

/// One frame, then silence — enough to reorder the field once.
class _FrameOnce extends TournamentLiveController {
  _FrameOnce(this._frame);

  final TournamentLiveStandings _frame;

  @override
  Stream<TournamentLiveStandings> build(String tournamentId) =>
      Stream.value(_frame);
}

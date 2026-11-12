import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/arena_faq_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/live_translations_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/lobby_extras_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/my_record_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/top_players_block.dart';

/// What sits under the schedule in the tournaments lobby.
///
/// It used to be two rows cut differently — 1:1 over 3:2 — and the first row's
/// second half was the viewer's record, which draws nothing for somebody who
/// has not finished a tournament: a half-width card beside a hole, over a row
/// whose edges met neither.
void main() {
  testWidgets('a wide window gets one grid: the leaders over the FAQ, the '
      'live boards beside them from the top', (tester) async {
    await _pump(tester, width: 1400, record: _record(tournaments: 0));

    final leaders = tester.getRect(find.byType(TopPlayersBlock));
    final faq = tester.getRect(find.byType(ArenaFaqBlock));
    final live = tester.getRect(find.byType(LiveTranslationsBlock));

    expect(leaders.left, faq.left);
    expect(leaders.right, faq.right);
    expect(faq.top, greaterThan(leaders.bottom));

    expect(live.top, leaders.top);
    expect(live.left, greaterThan(leaders.right));
    expect(live.right, moreOrLessEquals(1400, epsilon: 1));
  });

  testWidgets('the viewer\'s record, once there is one, heads the narrow '
      'column', (tester) async {
    await _pump(tester, width: 1400, record: _record(tournaments: 4));

    final leaders = tester.getRect(find.byType(TopPlayersBlock));
    final record = tester.getRect(find.byType(MyRecordBlock));
    final live = tester.getRect(find.byType(LiveTranslationsBlock));

    expect(record.top, leaders.top);
    expect(record.left, live.left);
    expect(record.right, live.right);
    expect(live.top, greaterThan(record.bottom));
  });

  testWidgets('a narrow window stacks them at full width', (tester) async {
    await _pump(tester, width: 600, record: _record(tournaments: 0));

    final leaders = tester.getRect(find.byType(TopPlayersBlock));
    final faq = tester.getRect(find.byType(ArenaFaqBlock));
    final live = tester.getRect(find.byType(LiveTranslationsBlock));

    expect(leaders.width, moreOrLessEquals(600, epsilon: 1));
    expect(faq.width, leaders.width);
    expect(live.width, leaders.width);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required TournamentRecord record,
}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tournamentRecordProvider.overrideWith((ref) async => record),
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
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: LobbyExtrasBlock()),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

TournamentRecord _record({required int tournaments}) => TournamentRecord(
  nickname: 'winged004',
  tournaments: tournaments,
  points: tournaments * 10,
  wins: tournaments,
  earned: 0,
  bySpeed: tournaments == 0
      ? const []
      : [
          TournamentSpeedRecord(
            speed: .blitz,
            tournaments: tournaments,
            points: tournaments * 10,
            wins: tournaments,
            earned: 0,
          ),
        ],
);

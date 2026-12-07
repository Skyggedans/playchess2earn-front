import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/join_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_row_detail.dart';

import '../../support/recording_analytics.dart';
import 'tournament_fixtures.dart';

final _serverNow = DateTime.utc(2026, 11, 12, 23, 13, 14);

/// A house arena as the lobby lists it: free, not started, nobody in it yet.
final _card = TournamentCard(
  id: 'arena-1',
  name: 'Hourly Blitz Arena',
  slug: 'arena-1',
  visibility: .public,
  status: .scheduled,
  source: .platform,
  variant: .classic,
  speed: .blitz,
  timeBaseMs: 180000,
  timeIncrementMs: 2000,
  startsAt: _serverNow.add(const Duration(minutes: 46, seconds: 46)),
  endsAt: _serverNow.add(const Duration(minutes: 91, seconds: 46)),
  durationMins: 45,
  playerCount: 0,
  maxPlayers: 500,
  prizeModel: .free,
  entryFee: 0,
  prizePool: 0,
  prizes: const [],
  minReputation: 0,
  recordingMode: .off,
  isRated: true,
  isJoined: false,
  serverNow: _serverNow,
);

/// The panel a schedule row opens into. It used to repeat the row — time
/// control, duration, a bare `0 / 500` — over two buttons that both only
/// opened the tournament page.
void main() {
  testWidgets('says when the event starts, and keeps counting', (tester) async {
    await _pump(tester, card: _card);

    expect(find.text('STARTS IN'), findsOneWidget);
    expect(find.text('46:46'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));

    expect(find.text('46:45'), findsOneWidget);
  });

  testWidgets('counts a running event down to its end', (tester) async {
    await _pump(
      tester,
      card: _card.copyWith(
        status: .running,
        startsAt: _serverNow.subtract(const Duration(minutes: 15)),
        endsAt: _serverNow.add(const Duration(minutes: 30)),
      ),
    );

    expect(find.text('ENDS IN'), findsOneWidget);
    expect(find.text('30:00'), findsOneWidget);
  });

  testWidgets('says in one line how an arena is played and scored', (
    tester,
  ) async {
    await _pump(tester, card: _card);

    expect(
      find.text(
        'Play as many games as you can in 45 min. A win is 2 points, a draw '
        '1, and two wins in a row double what comes next.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('invites the first entrant instead of showing an empty count', (
    tester,
  ) async {
    await _pump(tester, card: _card);

    expect(find.text('Be the first to join'), findsOneWidget);
    expect(find.text('0 / 500'), findsNothing);

    await _pump(tester, card: _card.copyWith(playerCount: 12));

    expect(find.text('12 / 500'), findsOneWidget);
    expect(find.text('Be the first to join'), findsNothing);
  });

  group('Join', () {
    testWidgets('enters a free event that has not started, in place', (
      tester,
    ) async {
      final repository = _Repository();
      var opened = 0;

      await _pump(
        tester,
        card: _card,
        token: 'token',
        repository: repository,
        onOpen: () => opened++,
      );

      await tester.tap(find.widgetWithText(GoldButton, 'Join'));
      await tester.pump();
      await tester.pump();

      expect(repository.joined, ['arena-1']);
      expect(opened, 0);
    });

    testWidgets('enters a running free event too — a house arena waits for '
        'its players', (tester) async {
      final repository = _Repository();
      var opened = 0;

      await _pump(
        tester,
        card: _card.copyWith(status: .running),
        token: 'token',
        repository: repository,
        onOpen: () => opened++,
      );

      await tester.tap(find.widgetWithText(GoldButton, 'Join'));
      await tester.pump();
      await tester.pump();

      expect(repository.joined, ['arena-1']);
      expect(opened, 0);
    });

    testWidgets('opens the page when the server refuses the entry', (
      tester,
    ) async {
      final repository = _Repository(isRefusing: true);
      var opened = 0;

      await _pump(
        tester,
        card: _card,
        token: 'token',
        repository: repository,
        onOpen: () => opened++,
      );

      await tester.tap(find.widgetWithText(GoldButton, 'Join'));
      await tester.pump();
      await tester.pump();

      // The page is where the eligibility panel says why.
      expect(opened, 1);
    });

    testWidgets('opens the page for a guest and for a paid entry', (
      tester,
    ) async {
      final cases = <(TournamentCard, String?)>[
        (_card, null),
        (_card.copyWith(entryFee: 5, prizeModel: .paidEntry), 'token'),
      ];

      for (final (card, token) in cases) {
        final repository = _Repository();
        var opened = 0;

        await _pump(
          tester,
          card: card,
          token: token,
          repository: repository,
          onOpen: () => opened++,
        );

        await tester.tap(find.widgetWithText(GoldButton, 'Join'));
        await tester.pump();
        await tester.pump();

        expect(repository.joined, isEmpty);
        expect(opened, 1);
      }
    });
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required TournamentCard card,
  String? token,
  _Repository? repository,
  VoidCallback? onOpen,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      // A second pump into the same scope would keep the first overrides.
      key: UniqueKey(),
      overrides: [
        sessionAccessTokenProvider.overrideWithValue(token),
        joinTournamentUseCaseProvider.overrideWithValue(
          JoinTournamentUseCase(
            repository: repository ?? _Repository(),
            analytics: silentAnalytics(),
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: TournamentRowDetail(card: card, onOpen: onOpen ?? () {}),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

/// Only the entry is answered; the panel asks for nothing else.
class _Repository implements TournamentsRepository {
  _Repository({this.isRefusing = false});

  final bool isRefusing;
  final List<String> joined = [];

  @override
  Future<Tournament> join({
    required String tournamentId,
    String? inviteToken,
  }) async {
    if (isRefusing) throw StateError('not eligible');

    joined.add(tournamentId);

    return tournamentFixture();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

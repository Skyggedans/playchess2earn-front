import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/pages/matchmaking_page.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/match_found_card.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_matchmaking.dart';

/// A search is bounded in time, and so is the wait for the server's first
/// answer: neither leaves the player on a spinner for ever (EG-764).
///
/// An automatic search that has found nobody within a minute is called off on
/// the server and says so, with a way to search again on the same terms and
/// a way to the lobby, where a game can be picked by hand. A page that has had
/// no answer at all within its own limit says that instead, with Try again and
/// Leave.
void main() {
  final l10n = t.matchmaking;

  group('a search that finds nobody', () {
    testWidgets(
      'a search nobody answers within a minute is called off on the server and says no opponent was found',
      (tester) async {
        final app = await _pump(tester);

        expect(find.text(l10n.searching.title), findsOneWidget);

        await tester.pump(const Duration(seconds: 59));

        expect(app.repository.cancels, 0);
        expect(find.text(l10n.searching.title), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        await _settle(tester);

        expect(app.repository.cancels, 1);
        expect(find.text(l10n.searching.title), findsNothing);
        expect(find.text(l10n.noOpponent.title), findsOneWidget);
      },
    );

    testWidgets('the searching card counts down to the minute it gives up at', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text(l10n.searching.timeLeft(time: '1:00')), findsOneWidget);

      await tester.pump(const Duration(seconds: 10));

      expect(find.text(l10n.searching.timeLeft(time: '0:50')), findsOneWidget);
    });

    testWidgets(
      'the no-opponent card offers Search again and Browse the lobby as full-size buttons',
      (tester) async {
        await _pump(tester);
        await _runOut(tester);

        // A free classic search: Play the computer is the primary action
        // there (EG-883), and these two stand beside each other under it.
        final searchAgain = tester.getSize(
          find.ancestor(
            of: find.text(l10n.noOpponent.searchAgain),
            matching: find.byType(GhostButton),
          ),
        );

        final browse = tester.getSize(
          find.ancestor(
            of: find.text(l10n.noOpponent.browseLobby),
            matching: find.byType(GhostButton),
          ),
        );

        for (final size in [searchAgain, browse]) {
          expect(size.height, greaterThanOrEqualTo(40));
          expect(size.width, greaterThanOrEqualTo(120));
        }
      },
    );

    testWidgets(
      'Search again starts the same search once more and gives it a fresh minute',
      (tester) async {
        final app = await _pump(tester);

        await _runOut(tester);
        await tester.tap(find.text(l10n.noOpponent.searchAgain));
        await _settle(tester);

        expect(app.repository.drafts, hasLength(2));
        expect(app.repository.drafts.last, app.repository.drafts.first);
        expect(find.text(l10n.searching.title), findsOneWidget);
        expect(find.text(l10n.noOpponent.title), findsNothing);

        await tester.pump(const Duration(seconds: 59));

        expect(app.repository.cancels, 1);
        expect(find.text(l10n.searching.title), findsOneWidget);
      },
    );

    testWidgets('Browse the lobby goes home', (tester) async {
      final app = await _pump(tester);

      await _runOut(tester);
      await tester.tap(find.text(l10n.noOpponent.browseLobby));
      await _settle(tester);

      expect(app.location, '/');
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('an offer that arrives in time is not called off', (
      tester,
    ) async {
      final app = await _pump(tester);

      await tester.pump(const Duration(seconds: 30));

      app.repository.push(_proposed);
      await _settle(tester);

      expect(find.byType(MatchFoundCard), findsOneWidget);

      await tester.pump(const Duration(seconds: 40));

      expect(app.repository.cancels, 0);
      expect(find.text(l10n.noOpponent.title), findsNothing);
    });
  });

  group('a page that cannot reach matchmaking', () {
    testWidgets(
      'a page left connecting past its limit says so and offers Try again and Leave as full-size buttons',
      (tester) async {
        await _pump(tester, isAnswering: false);

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        await tester.pump(const Duration(seconds: 14));

        expect(find.text(l10n.errors.stalled), findsNothing);

        await tester.pump(const Duration(seconds: 1));
        await _settle(tester);

        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text(l10n.errors.stalled), findsOneWidget);

        final retry = tester.getSize(
          find.ancestor(
            of: find.text(l10n.errors.retry),
            matching: find.byType(GoldButton),
          ),
        );

        final leave = tester.getSize(
          find.ancestor(
            of: find.text(l10n.errors.leave),
            matching: find.byType(GhostButton),
          ),
        );

        for (final size in [retry, leave]) {
          expect(size.height, greaterThanOrEqualTo(40));
          expect(size.width, greaterThanOrEqualTo(120));
        }
      },
    );

    testWidgets('Try again asks the server again', (tester) async {
      final app = await _pump(tester, isAnswering: false);

      await tester.pump(const Duration(seconds: 15));
      await _settle(tester);
      await tester.tap(find.text(l10n.errors.retry));
      await _settle(tester);

      expect(app.repository.currentCalls, 2);
      expect(find.text(l10n.errors.stalled), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('Leave calls the search off and goes home', (tester) async {
      final app = await _pump(tester, isAnswering: false);

      await tester.pump(const Duration(seconds: 15));
      await _settle(tester);
      await tester.tap(find.text(l10n.errors.leave));
      await _settle(tester);

      expect(app.repository.cancels, 1);
      expect(app.location, '/');
    });

    testWidgets(
      'a search refused by the server offers Try again, which asks once more',
      (tester) async {
        final app = await _pump(tester, isStartFailing: true);

        expect(find.text(l10n.errors.failed), findsOneWidget);

        await tester.tap(find.text(l10n.errors.retry));
        await _settle(tester);

        expect(app.repository.drafts, hasLength(2));
      },
    );
  });
}

class _Harness {
  _Harness(this.router, this.repository);

  final GoRouter router;
  final _Repository repository;

  String get location => router.routerDelegate.currentConfiguration.uri.path;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  bool isAnswering = true,
  bool isStartFailing = false,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final repository = _Repository(
    isAnswering: isAnswering,
    isStartFailing: isStartFailing,
  );

  final router = GoRouter(
    initialLocation: '/play',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/play',
        builder: (_, _) => const Scaffold(body: MatchmakingPage()),
      ),
    ],
  );

  addTearDown(router.dispose);

  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) async => _user),
      matchmakingRepositoryProvider.overrideWithValue(repository),
      matchmakingUpdatesRepositoryProvider.overrideWithValue(repository),
      // An Off draft asks for no capture, so these test the clocks alone.
      newGameDraftProvider.overrideWith(_OffDraft.new),
    ],
  );

  addTearDown(container.dispose);

  // Listened for the whole test, as bootstrap keeps it in the app.
  container.listen(captureGrantProvider, (_, _) {});

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await _settle(tester);

  return _Harness(router, repository);
}

/// Lets the server's answers, a rebuild and a navigation land. The search ring
/// spins for ever, so nothing settles on its own.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// Lets the search run out its minute.
Future<void> _runOut(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 60));
  await _settle(tester);
}

const _user = User(
  id: 1,
  email: 'winged004@example.com',
  nickname: 'winged004',
);

/// An unrecorded draft, fixed for the test rather than seeded from the region.
class _OffDraft extends NewGameDraft {
  @override
  Game build() => Game.defaults().copyWith(recordable: false);
}

/// Searches every time, counting what the page asks of the server. One whose
/// server is not answering never answers the first read; one whose search is
/// refused refuses every search, as a server does.
class _Repository extends FakeMatchmakingRepository {
  _Repository({required this._isAnswering, required this._isStartFailing});

  final bool _isAnswering;
  final bool _isStartFailing;
  final _updates = StreamController<MatchmakingState>.broadcast();

  final List<Game> drafts = [];
  int currentCalls = 0;
  int cancels = 0;

  void push(MatchmakingState state) => _updates.add(state);

  @override
  Future<MatchmakingState> current() {
    currentCalls++;

    return _isAnswering
        ? Future.value(MatchmakingState.idle)
        : Completer<MatchmakingState>().future;
  }

  @override
  Future<MatchmakingState> startSearch(Game draft, {bool? screenCapable}) {
    drafts.add(draft);

    if (_isStartFailing) {
      return Future.error(Exception('refused'));
    }

    return super.startSearch(draft, screenCapable: screenCapable);
  }

  @override
  Stream<MatchmakingState> watchState(int userId) => _updates.stream;

  @override
  Future<MatchmakingState> cancelSearch() async {
    cancels++;

    return MatchmakingState.idle;
  }
}

final _proposed = MatchmakingState(
  phase: .proposed,
  criteria: MatchmakingCriteria(
    bet: Money.parse('0', isoCode: 'USDT'),
    variant: .classic,
    timeLimit: .limited,
    side: .random,
    time: const Duration(minutes: 5),
    timeIncrement: const Duration(seconds: 3),
    recordable: false,
  ),
  pairing: MatchmakingPairing(
    id: 'p1',
    opponent: const User(id: 2, email: 'q@example.com', nickname: 'qwerty56'),
    opponentRating: 1269,
    yourRating: 1486,
    bet: Money.parse('0', isoCode: 'USDT'),
    payout: Money.parse('0', isoCode: 'USDT'),
    expiresAt: DateTime.now().add(const Duration(hours: 1)),
    youAccepted: false,
    opponentAccepted: false,
  ),
);

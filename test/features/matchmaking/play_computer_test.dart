import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/bot_game_terms.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/bot_level.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/errors/bot_game_exception.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/bot_game_repository.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/dialogs/bot_level_dialog.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/pages/matchmaking_page.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_matchmaking.dart';

/// A search that found nobody may become a game against the computer
/// (EG-883) — only when it was free, and only for the two variants the
/// computer plays. The level is picked in a dialog, the game keeps the
/// search's time control and side, and it opens as a matched game does.
void main() {
  final l10n = t.matchmaking;

  group('the offer', () {
    testWidgets(
      'a free classic search that found nobody offers the computer as the primary action, the other two staying',
      (tester) async {
        await _pump(tester);
        await _runOut(tester);

        final play = find.byKey(E2eKeys.matchmakingPlayComputer);

        expect(play, findsOneWidget);
        expect(find.text(l10n.noOpponent.playComputer), findsOneWidget);
        expect(tester.widget(play), isA<GoldButton>());
        expect(find.text(l10n.noOpponent.searchAgain), findsOneWidget);
        expect(find.text(l10n.noOpponent.browseLobby), findsOneWidget);

        final size = tester.getSize(play);

        expect(size.height, greaterThanOrEqualTo(40));
        expect(size.width, greaterThanOrEqualTo(200));
      },
    );

    testWidgets('a free antichess search offers it too', (tester) async {
      await _pump(tester, variant: .antiChess);
      await _runOut(tester);

      expect(find.byKey(E2eKeys.matchmakingPlayComputer), findsOneWidget);
    });

    testWidgets('a staked search never offers the computer', (tester) async {
      await _pump(tester, bet: 5);
      await _runOut(tester);

      expect(find.text(l10n.noOpponent.title), findsOneWidget);
      expect(find.byKey(E2eKeys.matchmakingPlayComputer), findsNothing);
    });

    testWidgets('a variant the computer does not play never offers it', (
      tester,
    ) async {
      await _pump(tester, variant: .atomic);
      await _runOut(tester);

      expect(find.text(l10n.noOpponent.title), findsOneWidget);
      expect(find.byKey(E2eKeys.matchmakingPlayComputer), findsNothing);
    });
  });

  group('the level picker', () {
    testWidgets('offers Easy, Medium and Hard with their ratings', (
      tester,
    ) async {
      await _pump(tester);
      await _runOut(tester);
      await tester.tap(find.byKey(E2eKeys.matchmakingPlayComputer));
      await _settle(tester);

      expect(find.byType(BotLevelDialog), findsOneWidget);

      for (final level in BotLevel.values) {
        final option = find.byKey(E2eKeys.botLevel(level.name));

        expect(option, findsOneWidget);
        expect(tester.getSize(option).height, greaterThanOrEqualTo(44));
      }

      expect(find.text(l10n.botLevel.easy), findsOneWidget);
      expect(find.text(l10n.botLevel.medium), findsOneWidget);
      expect(find.text(l10n.botLevel.hard), findsOneWidget);
      expect(find.textContaining('1000'), findsOneWidget);
      expect(find.textContaining('1500'), findsOneWidget);
      expect(find.textContaining('2000'), findsOneWidget);
    });

    testWidgets(
      'a level starts the game on the search terms, stays busy until the server answers, then opens the game',
      (tester) async {
        final app = await _pump(tester, side: .black);
        final answer = Completer<String>();

        app.bots.answer = () => answer.future;

        await _runOut(tester);
        await tester.tap(find.byKey(E2eKeys.matchmakingPlayComputer));
        await _settle(tester);
        await tester.tap(find.byKey(E2eKeys.botLevel('medium')));
        await _settle(tester);

        final terms = app.bots.terms.single;

        expect(terms.level, BotLevel.medium);
        expect(terms.variant, GameVariant.classic);
        expect(terms.side, app.draft.side);
        expect(terms.timeLimit, app.draft.timeLimit);
        expect(terms.time, app.draft.time);
        expect(terms.timeIncrement, app.draft.timeIncrement);

        // Busy: a second tap starts nothing.
        expect(find.byType(CircularProgressIndicator), findsWidgets);
        await tester.tap(find.byKey(E2eKeys.botLevel('hard')));
        await _settle(tester);
        expect(app.bots.terms, hasLength(1));

        answer.complete('g42');
        await _settle(tester);

        expect(app.location, '/g42');
        expect(find.text('game g42'), findsOneWidget);
      },
    );

    testWidgets('Cancel closes the picker and starts nothing', (tester) async {
      final app = await _pump(tester);

      await _runOut(tester);
      await tester.tap(find.byKey(E2eKeys.matchmakingPlayComputer));
      await _settle(tester);
      await tester.tap(find.text(l10n.botLevel.cancel));
      await _settle(tester);
      // The dialog's exit transition.
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(BotLevelDialog), findsNothing);
      expect(app.bots.terms, isEmpty);
      expect(find.text(l10n.noOpponent.title), findsOneWidget);
    });
  });

  group('a refused start', () {
    testWidgets('an active bot game with an id opens that game', (
      tester,
    ) async {
      final app = await _pump(tester);

      app.bots.answer = () =>
          Future.error(const BotGameActiveException(gameId: 'g7'));

      await _pickEasy(tester);

      expect(app.location, '/g7');
      expect(find.text(l10n.errors.botActive), findsOneWidget);
    });

    testWidgets('an active bot game without an id says so and the card stays', (
      tester,
    ) async {
      final app = await _pump(tester);

      app.bots.answer = () => Future.error(const BotGameActiveException());

      await _pickEasy(tester);

      expect(app.location, '/play');
      expect(find.byType(BotLevelDialog), findsNothing);
      expect(find.text(l10n.errors.botActiveNoGame), findsOneWidget);
      expect(find.text(l10n.noOpponent.title), findsOneWidget);
    });

    testWidgets('an unsupported variant says so and the card stays', (
      tester,
    ) async {
      final app = await _pump(tester);

      app.bots.answer = () =>
          Future.error(const BotVariantUnsupportedException());

      await _pickEasy(tester);

      expect(app.location, '/play');
      expect(find.text(l10n.errors.botUnsupported), findsOneWidget);
      expect(find.text(l10n.noOpponent.title), findsOneWidget);
    });

    testWidgets('any other failure says so and the card stays', (tester) async {
      final app = await _pump(tester);

      app.bots.answer = () => Future.error(
        DioException(requestOptions: RequestOptions(path: '/bot-games')),
      );

      await _pickEasy(tester);

      expect(app.location, '/play');
      expect(find.text(l10n.errors.botFailed), findsOneWidget);
      expect(find.text(l10n.noOpponent.title), findsOneWidget);
      expect(find.byKey(E2eKeys.matchmakingPlayComputer), findsOneWidget);
    });
  });
}

Future<void> _pickEasy(WidgetTester tester) async {
  await _runOut(tester);
  await tester.tap(find.byKey(E2eKeys.matchmakingPlayComputer));
  await _settle(tester);
  await tester.tap(find.byKey(E2eKeys.botLevel('easy')));
  await _settle(tester);
  await _settle(tester);
}

class _Harness {
  _Harness(this.router, this.bots, this.draft);

  final GoRouter router;
  final _Bots bots;
  final Game draft;

  String get location => router.routerDelegate.currentConfiguration.uri.path;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  num bet = 0,
  GameVariant variant = .classic,
  GameSideSelection side = .random,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final draft = Game.defaults().copyWith(
    recordable: false,
    bet: Money.fromNum(bet, isoCode: 'USDT'),
    variant: variant,
    side: side,
    timeLimit: .limited,
    time: const Duration(minutes: 5),
    timeIncrement: const Duration(seconds: 3),
  );

  final bots = _Bots();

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
      GoRoute(
        path: '/:id',
        builder: (_, state) =>
            Scaffold(body: Text('game ${state.pathParameters['id']}')),
      ),
    ],
  );

  addTearDown(router.dispose);

  final repository = FakeMatchmakingRepository();

  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) async => _user),
      matchmakingRepositoryProvider.overrideWithValue(repository),
      matchmakingUpdatesRepositoryProvider.overrideWithValue(repository),
      botGameRepositoryProvider.overrideWithValue(bots),
      newGameDraftProvider.overrideWith(() => _Draft(draft)),
    ],
  );

  addTearDown(container.dispose);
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

  return _Harness(router, bots, draft);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _runOut(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 60));
  await _settle(tester);
}

const _user = User(
  id: 1,
  email: 'winged004@example.com',
  nickname: 'winged004',
);

class _Draft extends NewGameDraft {
  _Draft(this._game);

  final Game _game;

  @override
  Game build() => _game;
}

/// Records every start and answers it as [answer] says — `g42` by default.
class _Bots implements BotGameRepository {
  final List<BotGameTerms> terms = [];

  Future<String> Function() answer = () async => 'g42';

  @override
  Future<String> start(BotGameTerms terms) {
    this.terms.add(terms);

    return answer();
  }
}

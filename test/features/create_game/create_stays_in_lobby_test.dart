import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/domain/usecases/create_public_game_use_case.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';

/// Posting a game used to navigate to the board and confirm afterwards, so the
/// toast naming the lobby place was read over a board — about a list the player
/// could no longer see. The mockup stays on the page (`design/home.jsx:33-37`):
/// the confirmation is read with the lobby underneath it.
Future<void> _pump(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(900, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: .min,
              children: [
                const Text('the lobby'),
                StartGameSection(
                  game: Game.defaults().copyWith(
                    bet: Money.fromNum(5, isoCode: 'USDT'),
                  ),
                  balance: 500,
                  onAddFunds: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/:id',
        builder: (_, state) =>
            Scaffold(body: Text('the board of ${state.pathParameters['id']}')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        // Signed in: a guest's Start goes to sign-in instead of posting.
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 7, nickname: 'winged004'),
        ),
        // The draft is a staked Full one, so Start asks for the screen, the
        // camera and the microphone first; here the browser grants them all.
        captureDevicesRepositoryProvider.overrideWithValue(
          FakeCaptureDevices(),
        ),
        // The whole waiting list, which the confirmation counts the new
        // game's place against — the new game among them.
        lobbyTopRowsProvider.overrideWith(
          (ref) async => Lobby(
            filteredTopic: '/topic/lobby/filter/test',
            page: domain.Page<Game, LobbySorting>(
              content: const IListConst<Game>([]),
              number: 0,
              totalPages: 15,
              totalElements: 45,
            ),
          ),
        ),
        createPublicGameUseCaseProvider.overrideWith(
          (ref) => CreatePublicGameUseCase(
            createGame: (game, {screenCapable}) async =>
                game.copyWith(id: 'g7', position: 5),
          ),
        ),
      ],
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

  await tester.pumpAndSettle();
}

Future<void> _post(WidgetTester tester) async {
  await tester.tap(find.text(t.home.cg.start));

  // The create future, then the frames the snack bar slides in on.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

void main() {
  testWidgets('posting a game leaves you in the lobby', (tester) async {
    await _pump(tester);
    await _post(tester);

    expect(find.text('the lobby'), findsOneWidget);
    expect(find.text('the board of g7'), findsNothing);
  });

  testWidgets('and the confirmation names the place it landed in', (
    tester,
  ) async {
    await _pump(tester);
    await _post(tester);

    // `design/home.jsx:35`: "added to the lobby at #5 of 45".
    expect(find.textContaining('#5 of 45'), findsOneWidget);
  });

  testWidgets('the button goes back to offering the next game', (tester) async {
    // It used to be left saying "Creating…" for good, which only went
    // unnoticed because the route swapped out from under it.
    await _pump(tester);
    await _post(tester);

    expect(find.text(t.home.cg.creating), findsNothing);
    expect(find.text(t.home.cg.start), findsOneWidget);
  });
}

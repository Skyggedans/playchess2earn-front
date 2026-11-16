import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/watch/presentation/blocks/featured_game.dart';

void main() {
  testWidgets('a crazyhouse hero board shows each hand at its own edge', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // After 1.e4 d5 2.exd5 Qxd5 each side holds a pawn; the hub watches from
    // white's side, so black's hand goes above the board.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [currentUserProvider.overrideWith((ref) async => null)],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: FeaturedGame(
                  state: GameState(
                    id: 'g1',
                    receivedAt: DateTime(2026, 10, 1),
                    fen:
                        'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR/Pp w KQkq - 0 3',
                    whitePlayerNickname: 'angryswan732',
                    blackPlayerNickname: 'kingslayer_x',
                    currentSide: .white,
                    lobbyGame: Game.defaults().copyWith(
                      id: 'g1',
                      variant: .crazyHouse,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final board = tester.getRect(find.byType(RawBoard));

    expect(
      tester.getRect(find.byKey(E2eKeys.pocketSlot('black', 'pawn'))).bottom,
      lessThanOrEqualTo(board.top),
    );
    expect(
      tester.getRect(find.byKey(E2eKeys.pocketSlot('white', 'pawn'))).top,
      greaterThanOrEqualTo(board.bottom),
    );
  });

  testWidgets('a titled player carries the title badge on the hero board, '
      'as on the grid card', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [currentUserProvider.overrideWith((ref) async => null)],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: FeaturedGame(
                  state: GameState(
                    id: 'g1',
                    receivedAt: DateTime(2026, 10, 1),
                    fen:
                        'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
                    whitePlayerNickname: 'angryswan732',
                    blackPlayerNickname: 'kingslayer_x',
                    lobbyGame: Game.defaults().copyWith(
                      id: 'g1',
                      whitePlayer: const User(
                        id: 1,
                        nickname: 'angryswan732',
                        title: 'GM',
                      ),
                      blackPlayer: const User(
                        id: 2,
                        nickname: 'kingslayer_x',
                        title: 'IM',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(TitleBadge), findsNWidgets(2));
    expect(find.text('GM'), findsOneWidget);
    expect(find.text('IM'), findsOneWidget);
  });
}

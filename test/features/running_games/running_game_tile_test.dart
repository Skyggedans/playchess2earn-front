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
import 'package:playchess2earn/src/features/running_games/presentation/widgets/running_game_tile.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

void main() {
  testWidgets('a running crazyhouse game keeps its hands beside the thumbnail', (
    tester,
  ) async {
    // The viewer plays black, so the thumbnail is seen from black: white's
    // hand above it, black's below — both inside the thumbnail's width.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [currentUserProvider.overrideWith((ref) async => null)],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Scaffold(
              body: SizedBox(
                width: 400,
                child: RunningGameTile(
                  gameState: GameState(
                    id: 'g1',
                    receivedAt: DateTime(2026, 10, 1),
                    fen:
                        'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR/Pp w KQkq - 0 3',
                    ownSide: .black,
                    currentSide: .white,
                    isSpectator: false,
                    lobbyGame: Game.defaults().copyWith(
                      id: 'g1',
                      variant: .crazyHouse,
                      whitePlayer: const User(id: 1, nickname: 'angryswan732'),
                      blackPlayer: const User(id: 2, nickname: 'you'),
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
    final white = tester.getRect(
      find.byKey(E2eKeys.pocketSlot('white', 'pawn')),
    );

    final black = tester.getRect(
      find.byKey(E2eKeys.pocketSlot('black', 'pawn')),
    );

    expect(tester.takeException(), isNull);
    expect(white.bottom, lessThanOrEqualTo(board.top));
    expect(black.top, greaterThanOrEqualTo(board.bottom));
    expect(white.left, greaterThanOrEqualTo(board.left));
  });
}

import 'package:chessground/chessground.dart' as cg;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';
import 'package:playchess2earn/src/features/settings/integration/board_preferences.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _viewer = User(id: 2, nickname: 'you');

const _fen = '4k3/4p3/8/8/4P3/8/8/4K3 b - - 0 1';

final _game = GameState(
  id: 'g1',
  receivedAt: DateTime(2026, 11, 24),
  fen: _fen,
  ownSide: .black,
  currentSide: .black,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    id: 'g1',
    whitePlayer: const User(id: 1, nickname: 'Moykin', rating: 1726),
    blackPlayer: _viewer,
  ),
);

const BoardAppearance _appearance = (
  pieceAssets: cg.PieceSet.cburnettAssets,
  colorScheme: cg.ChessboardColorScheme.brown,
);

/// The header the way the app has it: the session's eager watchers above the
/// chess icon that opens "My games".
class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(runningGamesProvider);
    ref.watch(runningGamesBoardImagesProvider);

    return const Align(alignment: .topRight, child: RunningGamesButton());
  }
}

Widget _app() {
  return ProviderScope(
    overrides: [
      currentUserProvider.overrideWith((ref) async => _viewer),
      runningGamesProvider.overrideWith(
        (ref) => Stream.value(<GameState>[_game].lock),
      ),
      boardAppearanceProvider.overrideWithValue(_appearance),
      boardPreferencesProvider.overrideWithValue((
        premove: false,
        autoQueen: false,
      )),
    ],
    child: TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: const Scaffold(body: _Header()),
      ),
    ),
  );
}

void main() {
  setUp(cg.ChessgroundImages.instance.clear);

  testWidgets(
    "the thumbnail's pieces are decoded while signed in, so the first frame of "
    'the opened popover already draws every one of them (EG-810)',
    (tester) async {
      await tester.pumpWidget(_app());
      await tester.pump();

      // The decode is real I/O: let it finish outside the fake clock, the way
      // a session's first seconds would before anyone opens the menu.
      await tester.runAsync(() async {
        for (final _ in Iterable<int>.generate(200)) {
          if (cg.ChessgroundImages.instance.isAllLoaded(
            _appearance.pieceAssets,
          )) {
            return;
          }

          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });

      expect(
        cg.ChessgroundImages.instance.isAllLoaded(_appearance.pieceAssets),
        isTrue,
        reason: 'nothing decodes the board pieces before the popover opens',
      );

      await tester.tap(find.byType(RunningGamesButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      // chessground paints the pieces in one painter, and paints none of them
      // until it holds every image of the set.
      final pieces = tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byType(RunningGamesCard),
              matching: find.byType(CustomPaint),
            ),
          )
          .map((paint) => paint.painter)
          .whereType<cg.PiecesPainter>()
          .toList();

      expect(pieces, hasLength(1));
      expect(pieces.single.imagesLoaded, isTrue);
    },
  );

  testWidgets(
    'the popover is painted once while it scales open, not once a frame '
    '(EG-810)',
    (tester) async {
      await tester.pumpWidget(_app());
      await tester.pump();

      final painted = <RenderObject>[];

      debugOnProfilePaint = painted.add;

      await tester.tap(find.byType(RunningGamesButton));

      // The dropdown's 200 ms open, frame by frame.
      for (final _ in Iterable<int>.generate(15)) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      debugOnProfilePaint = null;

      final title = tester.renderObject(
        find.text(t.runningGames.runningGamesCard.title),
      );

      final paints = painted.where((object) => identical(object, title)).length;

      expect(paints, inInclusiveRange(1, 2));
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/first_move_call.dart';

const _gameId = 'g1';
final _l10n = AppLocale.en.buildSync().game.firstMoveCall;

class _Feed extends GameStateFeed {
  _Feed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

GameState _state({
  GameStatus status = .started,
  GameSide currentSide = .white,
  GameSide? ownSide = .white,
  int fullMoves = 1,
  Duration? due = const Duration(seconds: 25),
}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  status: status,
  currentSide: currentSide,
  ownSide: ownSide,
  isSpectator: ownSide == null,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  fullMoves: fullMoves,
  firstMoveDueAt: due == null ? null : DateTime.now().add(due),
  firstMoveWindow: const Duration(seconds: 30),
);

Future<void> _pump(WidgetTester tester, GameState gameState) async {
  await tester.pumpWidget(
    ProviderScope(
      // A second pump into one scope would keep the first board.
      key: UniqueKey(),
      overrides: [
        gameStateFeedProvider(_gameId).overrideWith(() => _Feed(gameState)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SizedBox.square(
              dimension: 480,
              child: Stack(children: [FirstMoveCall(gameId: _gameId)]),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

/// EG-733: the first move has a deadline and a round is voided against the
/// side that misses it, and the only word of it was a caption under the
/// board. The player it is due from now has it across the top of the board.
void main() {
  testWidgets('the player whose first move is due is called to it, large', (
    tester,
  ) async {
    await _pump(tester, _state());

    expect(find.text(_l10n.title), findsOneWidget);
    // The seconds left, whichever of them this pump landed on.
    expect(find.textContaining(RegExp(r'^0:2\d$')), findsOneWidget);

    final title = tester.widget<Text>(find.text(_l10n.title));

    expect(title.style?.fontSize, greaterThanOrEqualTo(18));
  });

  testWidgets('it lets the board be played through it', (tester) async {
    await _pump(tester, _state());

    expect(
      find.ancestor(
        of: find.text(_l10n.title),
        matching: find.byWidgetPredicate(
          (widget) => widget is IgnorePointer && widget.ignoring,
        ),
      ),
      findsWidgets,
    );
  });

  testWidgets('nobody else is called: the opponent, a spectator', (
    tester,
  ) async {
    await _pump(tester, _state(currentSide: .black));

    expect(find.text(_l10n.title), findsNothing);

    await _pump(tester, _state(ownSide: null));

    expect(find.text(_l10n.title), findsNothing);
  });

  testWidgets('it is gone once the first moves are made or none is due', (
    tester,
  ) async {
    await _pump(tester, _state(fullMoves: 2));

    expect(find.text(_l10n.title), findsNothing);

    await _pump(tester, _state(due: null));

    expect(find.text(_l10n.title), findsNothing);

    await _pump(tester, _state(status: .resigned));

    expect(find.text(_l10n.title), findsNothing);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/history_block.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

const _gameId = 'g1';

/// The game feed without a socket behind it.
class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

/// Records where the list was asked to go.
class _RecordingHistory extends GameHistoryController {
  _RecordingHistory(this._steps);

  final List<String> _steps;

  @override
  Stream<GameState> build(String gameId) => const Stream.empty();

  @override
  Future<void> first() async => _steps.add('first');

  @override
  Future<void> last() async => _steps.add('last');

  @override
  Future<void> next() async => _steps.add('next');

  @override
  Future<void> previous() async => _steps.add('previous');
}

Future<List<String>> _pump(WidgetTester tester, {Widget? beside}) async {
  final steps = <String>[];

  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(_gameId).overrideWith(
          () => _StubGameStateFeed(
            GameState(
              receivedAt: DateTime(2026),
              id: _gameId,
              status: .inProgress,
              ownSide: .white,
              currentSide: .white,
            ),
          ),
        ),
        gameHistoryControllerProvider(
          _gameId,
        ).overrideWith(() => _RecordingHistory(steps)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                const HistoryBlock(gameId: _gameId),
                ?beside,
              ],
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));

  return steps;
}

/// The keyboard steps through a game (EG-732): Left and Right a move at a
/// time, Home and End to its ends.
void main() {
  testWidgets('the arrows, Home and End walk the move list', (tester) async {
    final steps = await _pump(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pump();

    expect(steps, ['previous', 'next', 'first', 'last']);
  });

  testWidgets('a text field being typed in keeps its arrows', (tester) async {
    final steps = await _pump(tester, beside: const TextField());

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();

    expect(steps, isEmpty);
  });
}

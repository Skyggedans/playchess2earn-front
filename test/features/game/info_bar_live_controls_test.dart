// The info bar's controls on a live board: what a tap on Resign and on the
// "…" menu's entries actually sends. The bar is where a desktop player
// resigns and asks for a move back; the compact `GameControls` bar has its
// own tests.
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/game_commands_use_case.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/info_bar_block.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/piece_icon.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/follow.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/follows.dart';

import '../../support/bundled_fonts.dart';

const _gameId = 'g1';

const _me = User(id: 1, nickname: 'you', rating: 1600);

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

class _StubSpectatorsFeed extends SpectatorsFeed {
  @override
  Stream<GameAudience> build(String gameId) =>
      Stream.value(const GameAudience());
}

class _RecordingCommands extends Fake implements GameCommandRepository {
  int offerDrawCalls = 0;
  int offerRevertMoveCalls = 0;
  int resignCalls = 0;

  @override
  void offerDraw({int? round}) => offerDrawCalls++;

  @override
  void offerRevertMove({int? round}) => offerRevertMoveCalls++;

  @override
  void resign({int? round}) => resignCalls++;
}

/// A board under way: both sides have moved, white (me) to play.
GameState _live() => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 22, 19, 5),
  timersUpdatedAt: DateTime(2026, 9, 22, 19, 5),
  ownSide: .white,
  currentSide: .white,
  status: .inProgress,
  fullMoves: 4,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'them',
  whitePlayerTime: const Duration(minutes: 5),
  blackPlayerTime: const Duration(minutes: 5),
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    recordable: false,
    whitePlayer: _me,
    blackPlayer: const User(id: 2, nickname: 'them', rating: 1600),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  GameState gameState,
  _RecordingCommands commands,
) async {
  tester.view.physicalSize = const Size(1600, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _me),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState)),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) => Stream.value(const GamePresence(gameId: _gameId)),
        ),
        spectatorsFeedProvider(_gameId).overrideWith(_StubSpectatorsFeed.new),
        gameCommandsUseCaseProvider(_gameId).overrideWith(
          (ref) => GameCommandsUseCase(gameCommandRepository: commands),
        ),
        followCountsProvider(1).overrideWith(
          (ref) async => const FollowCounts(followers: 0, following: 0),
        ),
        followCountsProvider(2).overrideWith(
          (ref) async => const FollowCounts(followers: 0, following: 0),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: InfoBarBlock(gameId: _gameId)),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// The "…" menu opens in an overlay with its own animation.
Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.more_horiz));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  // The menu is as wide as its widest entry, up to Material's cap; in the
  // placeholder face every glyph is a square and the widest label overruns
  // it. The labels take the theme's family, which the bundle carries.
  setUpAll(loadBundledFonts);

  // The bar carries the game's one set of controls (EG-731): the same phase
  // button, menu and questions the phone tiers show beside the move bar. It
  // used to have a simpler set of its own, in which a move-back went out
  // unasked and there was no fifteen seconds.
  testWidgets("the menu's Request move-back asks first, then sends the "
      'take-back request', (tester) async {
    final commands = _RecordingCommands();

    await _pump(tester, _live(), commands);
    await _openMenu(tester);
    await tester.tap(find.byKey(E2eKeys.gameTakeback));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(commands.offerRevertMoveCalls, 0);

    await tester.tap(find.byKey(E2eKeys.gameTakebackConfirm));
    await tester.pump();

    expect(commands.offerRevertMoveCalls, 1);
    expect(commands.offerDrawCalls, 0);
  });

  testWidgets("the menu's Propose a draw sends the draw offer", (tester) async {
    final commands = _RecordingCommands();

    await _pump(tester, _live(), commands);
    await _openMenu(tester);
    await tester.tap(find.byKey(E2eKeys.gameOfferDraw));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Asked first while "Confirm resign & draw offers" is on, as it is by
    // default; sent at once with it off.
    final confirm = find.byKey(E2eKeys.gameOfferDrawConfirm);

    if (confirm.evaluate().isNotEmpty) {
      await tester.tap(confirm);
      await tester.pump();
    }

    expect(commands.offerDrawCalls, 1);
    expect(commands.offerRevertMoveCalls, 0);
  });

  testWidgets('the menu offers the fifteen seconds on a board with a clock', (
    tester,
  ) async {
    await _pump(tester, _live(), _RecordingCommands());
    await _openMenu(tester);

    expect(find.text(t.game.controls.addTimeOffer), findsOneWidget);
  });

  testWidgets('Resign asks first, and confirming sends it', (tester) async {
    final commands = _RecordingCommands();

    await _pump(tester, _live(), commands);
    await tester.tap(find.byKey(E2eKeys.gameResign));
    await tester.pump();

    expect(commands.resignCalls, 0);

    await tester.tap(find.byKey(E2eKeys.gameResignConfirm));
    await tester.pump();

    expect(commands.resignCalls, 1);
  });

  // A crazyhouse capture goes into the capturer's hand, beside the board;
  // the captured-pieces row would show it twice, and its material count is
  // no count at all when pieces come back.
  testWidgets('a crazyhouse board shows no captured pieces in the bar', (
    tester,
  ) async {
    // Black took a pawn; white, to move, shows "to move" in its place.
    final captured = _live().copyWith(
      capturedPieces: {Piece.whitePawn: 1}.lock,
    );

    await _pump(tester, captured, _RecordingCommands());

    expect(find.byType(PieceIcon), findsWidgets);

    // A fresh scope: a second pumpWidget into the same one keeps its overrides.
    await tester.pumpWidget(const SizedBox());
    await _pump(
      tester,
      captured.copyWith(
        lobbyGame: captured.lobbyGame!.copyWith(variant: .crazyHouse),
      ),
      _RecordingCommands(),
    );

    expect(find.byType(PieceIcon), findsNothing);
  });

  testWidgets('declining the resign question sends nothing and brings the '
      'button back', (tester) async {
    final commands = _RecordingCommands();

    await _pump(tester, _live(), commands);
    await tester.tap(find.byKey(E2eKeys.gameResign));
    await tester.pump();

    expect(find.byKey(E2eKeys.gameResign), findsNothing);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();

    expect(commands.resignCalls, 0);
    expect(find.byKey(E2eKeys.gameResign), findsOneWidget);
  });
}

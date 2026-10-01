import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/application/game_errors_provider.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/request_game_snapshot_use_case.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_refusal_listener.dart';

const _gameId = 'g1';

final _l10n = AppLocale.en.buildSync().game;

final _stake = Money.fromNum(10, isoCode: 'USDT');

/// A staked board that has just finished a round.
class _StubGameStateFeed extends GameStateFeed {
  @override
  Stream<GameState> build(String gameId) => Stream.value(
    GameState(
      id: _gameId,
      receivedAt: DateTime(2026, 9, 30, 12),
      status: .resigned,
      isSpectator: false,
      lobbyGame: Game.defaults().copyWith(id: _gameId, bet: _stake),
    ),
  );
}

/// Counts the snapshots the listener asks the server for.
class _SnapshotCounter implements GameRepository {
  var requests = 0;

  @override
  Future<Game> getById(String id) async => Game.defaults().copyWith(id: id);

  @override
  Stream<GameState> watchState() => const Stream.empty();

  @override
  void requestSnapshot() => requests++;
}

/// The listener on its own, fed refusals through the returned controller as
/// the server's private topic would.
Future<(StreamController<StompException>, _SnapshotCounter)> _pump(
  WidgetTester tester,
) async {
  final refusals = StreamController<StompException>.broadcast();
  final snapshots = _SnapshotCounter();

  addTearDown(refusals.close);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gameErrorsProvider.overrideWith((ref) => refusals.stream),
        gameStateFeedProvider(_gameId).overrideWith(_StubGameStateFeed.new),
        requestGameSnapshotUseCaseProvider(
          _gameId,
        ).overrideWithValue(RequestGameSnapshotUseCase(repository: snapshots)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: GameRefusalListener(gameId: _gameId)),
        ),
      ),
    ),
  );

  await tester.pump();

  return (refusals, snapshots);
}

Future<void> _deliver(
  WidgetTester tester,
  StreamController<StompException> refusals,
  StompErrorCode code, [
  String message = 'refused',
]) async {
  refusals.add(StompException(code, message));

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  final amount = formatMoneyNoTrailingZeroes(_stake);

  testWidgets('a refused stake of my own is said, with the amount', (
    tester,
  ) async {
    final (refusals, _) = await _pump(tester);

    await _deliver(tester, refusals, .stakeRefused, 'Insufficient funds');

    expect(find.text(_l10n.stakeRefusal.mine(amount: amount)), findsOneWidget);
  });

  testWidgets("the opponent's refusal says only that it is theirs", (
    tester,
  ) async {
    // The server gives no reason for the other player's refusal, and the
    // snack invents none: their balance and limits are nobody else's business.
    final (refusals, _) = await _pump(tester);

    await _deliver(tester, refusals, .opponentStakeRefused);

    expect(
      find.text(_l10n.stakeRefusal.opponent(amount: amount)),
      findsOneWidget,
    );
  });

  testWidgets('a rejected move is said, and the board is put back', (
    tester,
  ) async {
    // The board shows a move the moment it is dropped, and a refused one
    // sends no frame to take it back: without a fresh snapshot the piece
    // stays where the player left it while their clock runs.
    final (refusals, snapshots) = await _pump(tester);

    await _deliver(tester, refusals, .moveNotValid, 'Move is illegal');

    expect(find.text(_l10n.refusal.moveRejected), findsOneWidget);
    expect(snapshots.requests, 1);
  });

  testWidgets('a duplicate move is put right without a word', (tester) async {
    // A move sent twice is refused the second time; the first went through,
    // so there is nothing to tell the player, only a board to bring level.
    final (refusals, snapshots) = await _pump(tester);

    await _deliver(tester, refusals, .moveOutOfOrder);

    expect(find.byType(SnackBar), findsNothing);
    expect(snapshots.requests, 1);
  });

  testWidgets('an action that lost the race asks for another try', (
    tester,
  ) async {
    // The server republishes the board with the refusal (GR-INTER-01), so no
    // snapshot is asked for.
    final (refusals, snapshots) = await _pump(tester);

    await _deliver(tester, refusals, .gameStateStale);

    expect(find.text(_l10n.refusal.stale), findsOneWidget);
    expect(snapshots.requests, 0);
  });

  testWidgets('an offer already standing is said', (tester) async {
    final (refusals, _) = await _pump(tester);

    await _deliver(tester, refusals, .offerAlreadySent);

    expect(find.text(_l10n.refusal.offerPending), findsOneWidget);
  });

  testWidgets("a refused rematch is explained in the server's words", (
    tester,
  ) async {
    // One code covers the rematch limit, an arena board and a board still
    // holding a stake; the message is where the server says which.
    final (refusals, _) = await _pump(tester);

    await _deliver(
      tester,
      refusals,
      .unableToConfirmOffer,
      'This board has reached its rematch limit — start a new game',
    );

    expect(
      find.text('This board has reached its rematch limit — start a new game'),
      findsOneWidget,
    );
  });

  testWidgets('giving time with no clock running is said', (tester) async {
    final (refusals, _) = await _pump(tester);

    await _deliver(tester, refusals, .unableToAddTime);

    expect(find.text(_l10n.refusal.noClock), findsOneWidget);
  });

  testWidgets('a refusal this build has no words for shows the server\'s', (
    tester,
  ) async {
    final (refusals, _) = await _pump(tester);

    await _deliver(tester, refusals, .unknown, 'Something the server added');

    expect(find.text('Something the server added'), findsOneWidget);
  });

  testWidgets('a chat refusal is not the board\'s to show', (tester) async {
    final (refusals, snapshots) = await _pump(tester);

    await _deliver(tester, refusals, .chatRateLimited);

    expect(find.byType(SnackBar), findsNothing);
    expect(snapshots.requests, 0);
  });

  testWidgets('an answer to an offer since replaced is said', (tester) async {
    // The player pressed Accept or Decline on an offer the opponent had
    // already taken back and made again; the board shows the new one, and
    // the frames that brought it need no snapshot.
    final (refusals, snapshots) = await _pump(tester);

    await _deliver(tester, refusals, .offerMismatch);

    expect(find.text(_l10n.refusal.offerReplaced), findsOneWidget);
    expect(snapshots.requests, 0);
  });

  testWidgets(
    'a command from a round that is over is put right without a word',
    (tester) async {
      // A late copy of something sent in the round before: the player did
      // nothing just now, and the board only needs bringing level — a move
      // among those commands still shows where it was dropped.
      final (refusals, snapshots) = await _pump(tester);

      await _deliver(tester, refusals, .roundMismatch);

      expect(find.byType(SnackBar), findsNothing);
      expect(snapshots.requests, 1);
    },
  );
}

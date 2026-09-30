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
import 'package:playchess2earn/src/features/game/presentation/widgets/stake_refusal_listener.dart';

const _gameId = 'g1';

final _l10n = AppLocale.en.buildSync().game.stakeRefusal;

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

/// The listener on its own, fed refusals through the returned controller as
/// the server's private topic would.
Future<StreamController<StompException>> _pump(WidgetTester tester) async {
  final refusals = StreamController<StompException>.broadcast();

  addTearDown(refusals.close);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gameErrorsProvider.overrideWith((ref) => refusals.stream),
        gameStateFeedProvider(_gameId).overrideWith(_StubGameStateFeed.new),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: StakeRefusalListener(gameId: _gameId)),
        ),
      ),
    ),
  );

  await tester.pump();

  return refusals;
}

Future<void> _deliver(
  WidgetTester tester,
  StreamController<StompException> refusals,
  StompException refusal,
) async {
  refusals.add(refusal);

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  final amount = formatMoneyNoTrailingZeroes(_stake);

  testWidgets('a refused stake of my own is said, with the amount', (
    tester,
  ) async {
    final refusals = await _pump(tester);

    await _deliver(
      tester,
      refusals,
      StompException(StompErrorCode.stakeRefused, 'Insufficient funds'),
    );

    expect(find.text(_l10n.mine(amount: amount)), findsOneWidget);
  });

  testWidgets("the opponent's refusal says only that it is theirs", (
    tester,
  ) async {
    // The server gives no reason for the other player's refusal, and the
    // snack invents none: their balance and limits are nobody else's business.
    final refusals = await _pump(tester);

    await _deliver(
      tester,
      refusals,
      StompException(
        StompErrorCode.opponentStakeRefused,
        'Your opponent cannot stake on this rematch right now',
      ),
    );

    expect(find.text(_l10n.opponent(amount: amount)), findsOneWidget);
  });

  testWidgets('a refusal that is not about a stake is left alone', (
    tester,
  ) async {
    final refusals = await _pump(tester);

    await _deliver(
      tester,
      refusals,
      StompException(StompErrorCode.offerAlreadySent, 'Offer has been sent'),
    );

    expect(find.byType(SnackBar), findsNothing);
  });
}

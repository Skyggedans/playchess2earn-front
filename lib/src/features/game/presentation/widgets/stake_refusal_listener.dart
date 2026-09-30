import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/game/application/game_errors_provider.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';

/// Tells the player when a staked rematch could not be played for its stake.
///
/// The server refuses it privately (GR-INTER-16): to the player who asked or
/// accepted, with STAKE_REFUSED when the stake is theirs and
/// OPPONENT_STAKE_REFUSED when it is the other player's. Nothing else on the
/// page reads game refusals, so without this the button would simply do
/// nothing. Draws nothing itself.
class StakeRefusalListener extends ConsumerWidget {
  const StakeRefusalListener({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watched rather than read when a refusal lands: the amount is the one on
    // the board, and watching keeps the feed that knows it alive.
    final stake = ref.watch(
      gameStateFeedProvider(_gameId).select((s) => s.value?.lobbyGame?.bet),
    );

    ref.listen<AsyncValue<StompException>>(gameErrorsProvider, (_, next) {
      final refusal = next.value;

      if (refusal == null) return;

      final amount = stake == null ? '' : formatMoneyNoTrailingZeroes(stake);
      final l10n = context.t.game.stakeRefusal;

      final message = switch (refusal.code) {
        .stakeRefused => l10n.mine(amount: amount),
        .opponentStakeRefused => l10n.opponent(amount: amount),
        _ => null,
      };

      if (message != null) AppSnack.of(context).error(message);
    });

    return const SizedBox.shrink();
  }
}

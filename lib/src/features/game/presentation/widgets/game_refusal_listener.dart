import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/game/application/game_errors_provider.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';

/// Tells the player why a command of theirs was refused, and puts the board
/// right when the refused command was a move.
///
/// The server sends a refusal only to the player who sent the command, on
/// their own error topic (GR-INTER-02). Refusals used to go to the game's error
/// topic, where the feed took them for stream errors and nobody showed them: a
/// button simply did nothing (EG-430).
///
/// A refused move sends no frame back, and the board already shows the move as
/// it was made, ahead of the server (EG-798). It is taken back off at once,
/// and a fresh snapshot brings the board level with the game's position.
/// Draws nothing itself.
class GameRefusalListener extends ConsumerWidget {
  const GameRefusalListener({super.key, required this._gameId});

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

      if (_isRefusedMove(refusal.code)) {
        ref.read(gameStateFeedProvider(_gameId).notifier).withdrawAnticipated();
        ref.read(requestGameSnapshotUseCaseProvider(_gameId))();
      }

      final amount = stake == null ? '' : formatMoneyNoTrailingZeroes(stake);
      final message = _messageFor(context, refusal, amount);

      if (message != null) AppSnack.of(context).error(message);
    });

    return const SizedBox.shrink();
  }
}

/// A refusal of a move: the board shows the move as it was dropped, and no
/// frame will take it back. A command from a round the board has left counts
/// too — it may have been a move, and a snapshot costs nothing when it was not.
bool _isRefusedMove(StompErrorCode code) => switch (code) {
  .moveNotValid ||
  .noPieceAtSquare ||
  .notYourTurn ||
  .moveOutOfOrder ||
  .roundMismatch ||
  .gameNotStarted => true,
  _ => false,
};

/// What the player is told, or null when a refusal needs no words: a move sent
/// twice, out of turn or after the game ended — or any command from a round
/// that is over, a late copy the player did not just send — is put right by
/// the board alone.
String? _messageFor(
  BuildContext context,
  StompException refusal,
  String amount,
) {
  final l10n = context.t.game;
  final serverSays = refusal.message?.trim() ?? '';

  return switch (refusal.code) {
    .stakeRefused => l10n.stakeRefusal.mine(amount: amount),
    .opponentStakeRefused => l10n.stakeRefusal.opponent(amount: amount),
    .moveNotValid || .noPieceAtSquare => l10n.refusal.moveRejected,
    .notYourTurn ||
    .moveOutOfOrder ||
    .roundMismatch ||
    .gameNotStarted => null,
    .gameStateStale => l10n.refusal.stale,
    .offerAlreadySent => l10n.refusal.offerPending,
    .offerMismatch => l10n.refusal.offerReplaced,
    .offerSentToSelf => l10n.refusal.ownOffer,
    .userNotInGame => l10n.refusal.notAPlayer,
    .unableToCancelGame => l10n.refusal.cannotAbort,
    // One code for the rematch limit, an arena board and a board still holding
    // a stake: the server's message is where it says which.
    .unableToConfirmOffer =>
      serverSays.isEmpty ? l10n.refusal.cannotConfirm : serverSays,
    .unableToRevertMove => l10n.refusal.cannotTakeBack,
    .unableToAddTime => l10n.refusal.noClock,
    .gameNotFound => l10n.refusal.gameGone,
    .unknown => serverSays.isEmpty ? l10n.refusal.generic : serverSays,
    // Chat refusals travel on the chat's own topic; one here is not the board's.
    _ => null,
  };
}

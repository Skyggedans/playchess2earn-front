import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/create_game/integration/draft.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/dialogs/dispute_dialog.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/game_state_extensions.dart';
import 'package:playchess2earn/src/features/game/presentation/game_deadline.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_action_button.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/payout_breakdown.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/rematch_stake_gate.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/result_celebration.dart';
import 'package:playchess2earn/src/features/user/integration/pgn.dart';

/// The four endings the card has to tell apart.
///
/// One card used to serve all of them off six booleans and a seven-arm ternary,
/// which is how an abort ended up wearing the draw's grey and offering a rematch
/// of a game that never started. [watched] is the case the mockup does not draw
/// and the code needs: a spectator, or a terminal frame that named no winner.
enum _Outcome {
  won,
  lost,
  drawn,
  aborted,
  watched;

  static _Outcome of(GameState gameState) {
    final winner = gameState.winnerSide;

    if (gameState.status == .aborted) return .aborted;

    if (gameState.status == .drawn) return .drawn;

    if (gameState.isSpectator || winner == null) return .watched;

    return winner == gameState.ownSide ? .won : .lost;
  }

  Color get color => switch (this) {
    .won => Palette.green,
    .lost => Palette.red,
    // Gold, not grey: a draw and a refund are both outcomes where the money came
    // back, and the mockup gives them the same tone for that reason.
    .drawn || .aborted => Palette.yellow,
    .watched => Palette.inkDim,
  };

  IconData get icon => switch (this) {
    .won || .watched => Icons.emoji_events,
    .lost => Icons.flag,
    .drawn => Icons.check_circle_outline,
    .aborted => Icons.shield_outlined,
  };
}

/// The game-over result, presented as a centered popup card over a blurred,
/// dimming scrim — outcome glyph, headline, how it ended, what it was worth and
/// the way out. Mirrors the "Game — Finished" mockup.
class ResultPopup extends ConsumerWidget {
  const ResultPopup({
    super.key,
    required this._gameId,
    required this._gameState,
    required this._meIsOfferer,
    required this._onDismiss,
  });

  final String _gameId;
  final GameState _gameState;
  final bool _meIsOfferer;
  final VoidCallback _onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game;
    final outcome = _Outcome.of(_gameState);
    final isForfeit = _gameState.status == .forfeited;
    final reason = _gameState.conclusionReason;

    // A capture that stayed down past its lapse is a forfeit of its own: the
    // recording's 30 seconds decided it, not the connection's grace window.
    final isCaptureLost = isForfeit && reason == .captureLost;

    // An arena pairing forfeited for a first move never made was not a lost
    // connection: it reads as the plain loss or win it is, and the ending line
    // says why. Nor was a lapsed capture, which has words of its own.
    final isLostConnection =
        isForfeit && reason != .noFirstMove && !isCaptureLost;

    final isSpectator = _gameState.isSpectator;

    final ratingDelta = isSpectator
        ? null
        : _gameState.ownSide == .white
        ? _gameState.whiteRatingDelta
        : _gameState.ownSide == .black
        ? _gameState.blackRatingDelta
        : null;

    final headline = switch (outcome) {
      .aborted => l10n.gameAborted,
      .drawn => l10n.draw,
      .won when isCaptureLost => l10n.result.captureWonTitle,
      .won when isLostConnection => l10n.result.abandonmentTitle,
      .won => l10n.result.youWon,
      .lost when isCaptureLost => l10n.result.captureLostTitle,
      .lost when isLostConnection => l10n.result.forfeitTitle,
      .lost => l10n.result.youLost,
      .watched =>
        _gameState.winnerSide == null
            ? l10n.result.gameOver
            : l10n.sideIsVictorious(
                context: SideContext.values.byName(_gameState.winnerSide!.name),
              ),
    };

    final grace = _gameState.disconnectGrace;

    final opponent =
        (_gameState.ownSide == .white
            ? _gameState.blackPlayerNickname
            : _gameState.whitePlayerNickname) ??
        '';

    // A forfeit says what happened in its own words: the generic ending line
    // ("Black disconnected") doesn't explain the grace window that decided it.
    // A lapsed capture had the recording's 30 seconds instead of that window,
    // and only a player has an opponent to name: a spectator's ending line
    // already names the player whose recording stopped.
    final forfeitNote = switch ((outcome, grace)) {
      (.lost, _) when isCaptureLost => l10n.result.captureLostSubtitle,
      (.won, _) when isCaptureLost => l10n.result.opponentCaptureLostSubtitle(
        opponent: opponent,
      ),
      (.lost, final Duration window) when isLostConnection =>
        l10n.result.forfeitSubtitle(grace: formatCountdown(window)),
      (_, final Duration window) when isLostConnection =>
        l10n.result.opponentForfeitSubtitle(
          opponent: opponent,
          grace: formatCountdown(window),
        ),
      _ => null,
    };

    final glyph = Icon(
      // A forfeit is not a flag somebody chose to raise — the mockup's bolt
      // says "connection", which is what actually happened here, and a lapsed
      // capture is the recording that went dark.
      switch (outcome) {
        .lost when isCaptureLost => Icons.videocam_off_outlined,
        .lost when isLostConnection => Icons.bolt,
        _ => outcome.icon,
      },
      size: 56,
      color: outcome.color,
    );

    // A page-level modal: blur + dim the whole page behind the card, which
    // scrolls/centres so it can't overflow on short viewports. It closes the
    // ways a modal does — its cross, Escape, a tap on the dimmed page — and
    // not only by Analyze, which used to be the one way out (EG-799).
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _onDismiss},
      child: Focus(
        autofocus: true,
        child: BackdropFilter(
          key: E2eKeys.gameResult,
          filter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: GestureDetector(
            behavior: .opaque,
            onTap: _onDismiss,
            child: ColoredBox(
              color: Palette.overlayScrim,
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: ResultEntrance(
                            // The card's own taps stay on the card.
                            child: GestureDetector(
                              behavior: .opaque,
                              onTap: () {},
                              child: Stack(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 30,
                                      vertical: 34,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Palette.navy2,
                                      border: Border.all(
                                        color: Palette.lineStrong,
                                      ),
                                      borderRadius: AppRadii.brXl,
                                    ),
                                    child: Column(
                                      mainAxisSize: .min,
                                      children: [
                                        if (outcome == .won)
                                          WinBurst(
                                            color: outcome.color,
                                            child: glyph,
                                          )
                                        else ...[
                                          glyph,
                                          const SizedBox(height: 8),
                                        ],
                                        Text(
                                          headline,
                                          textAlign: .center,
                                          style: AppText.display.copyWith(
                                            fontSize: 38,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        GameEndingText(
                                          gameState: _gameState,
                                          style: AppText.caption,
                                        ),
                                        if (forfeitNote != null) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            forfeitNote,
                                            textAlign: .center,
                                            style: AppText.caption.copyWith(
                                              color: Palette.inkDim,
                                            ),
                                          ),
                                        ],
                                        _ResultFigure(
                                          gameState: _gameState,
                                          outcome: outcome,
                                        ),
                                        if (outcome == .aborted) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            l10n.result.noRatingChange,
                                            textAlign: .center,
                                            style: AppText.caption.copyWith(
                                              color: Palette.inkDim,
                                            ),
                                          ),
                                        ],
                                        if (!isSpectator &&
                                            outcome != .aborted &&
                                            ratingDelta != null &&
                                            ratingDelta != 0) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            ratingDelta > 0
                                                ? '+$ratingDelta'
                                                : '$ratingDelta',
                                            style: AppText.bodyStrong.copyWith(
                                              color: ratingDelta > 0
                                                  ? Palette.green
                                                  : Palette.red,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ],
                                        // An aborted game refunds both stakes, and that is
                                        // exactly what the breakdown says (no winner ⇒ the
                                        // refund row, no rake) — hiding it left the player
                                        // with no statement of where the money went.
                                        if (!isSpectator)
                                          PayoutBreakdown(
                                            gameState: _gameState,
                                          ),
                                        if (_gameState.rematchOffered) ...[
                                          const SizedBox(height: 14),
                                          Text(
                                            _meIsOfferer
                                                ? l10n.rematchOfferSent
                                                : l10n.rematchOffered,
                                            textAlign: .center,
                                            style: AppText.caption.copyWith(
                                              color: Palette.yellowSoft,
                                            ),
                                          ),
                                        ],
                                        _ResultActions(
                                          gameId: _gameId,
                                          gameState: _gameState,
                                          outcome: outcome,
                                          meIsOfferer: _meIsOfferer,
                                          onDismiss: _onDismiss,
                                        ),
                                        if (!isSpectator)
                                          _ShareLink(gameState: _gameState),
                                        // Only where it is the question a player actually has:
                                        // a forfeit is the one ending where the result may not
                                        // have been theirs to lose.
                                        if (isForfeit && outcome == .lost)
                                          TextButton(
                                            onPressed: () => DisputeDialog.show(
                                              context,
                                              _gameId,
                                            ),
                                            style: TextButton.styleFrom(
                                              foregroundColor: Palette.inkDim,
                                            ),
                                            child: Text(
                                              l10n.dispute.link,
                                              textAlign: .center,
                                              style: AppText.caption,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  PositionedDirectional(
                                    top: 8,
                                    end: 8,
                                    child: _CloseButton(onPressed: _onDismiss),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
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
  }
}

/// The card's cross: closes it onto the analysis underneath, as Analyze does.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this._onPressed});

  final VoidCallback _onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: E2eKeys.gameResultClose,
      onPressed: _onPressed,
      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
      icon: const Icon(Icons.close, size: 20),
      color: Palette.inkDim,
    );
  }
}

/// The one number the card is really about.
///
/// The mockup puts money here, not the match score: on a board played for a
/// stake, "+$8" is the result and "1 – 0" is a detail. The score is still what a
/// spectator and a casual game get, because for them there is no money to show.
class _ResultFigure extends StatelessWidget {
  const _ResultFigure({required this.gameState, required this.outcome});

  final GameState gameState;
  final _Outcome outcome;

  @override
  Widget build(BuildContext context) {
    final stake = gameState.stakeAmount;
    final hasMoney = !gameState.isSpectator && stake != null && !stake.isZero;

    if (!hasMoney) {
      // An aborted game with nothing staked has no figure worth the space.
      if (outcome == .aborted) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(
          key: E2eKeys.gameSeriesScore,
          gameState.ownSeriesScore,
          style: AppText.display.copyWith(
            fontSize: 44,
            color: outcome.color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }

    // The word rather than a number: nothing was won or lost, the stake simply
    // came back, and "±0" would read as a result.
    if (outcome == .aborted) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(
          context.t.game.result.refund,
          style: AppText.display.copyWith(fontSize: 26, color: outcome.color),
        ),
      );
    }

    final rake =
        gameState.rakeAmount ?? Money.fromNumWithCurrency(0, stake.currency);

    final (String sign, Money amount) = switch (outcome) {
      // What actually lands on the balance: the pot less the house cut.
      .won => ('+', stake - rake),
      .lost => ('−', stake),
      _ => ('±', Money.fromNumWithCurrency(0, stake.currency)),
    };

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        mainAxisSize: .min,
        children: [
          Text(
            sign,
            style: AppText.display.copyWith(fontSize: 44, color: outcome.color),
          ),
          const SizedBox(width: 2),
          CoinAmount(
            amount: formatMoneyNoTrailingZeroes(amount),
            size: 28,
            color: outcome.color,
            style: AppText.display.copyWith(fontSize: 44, color: outcome.color),
          ),
        ],
      ),
    );
  }
}

/// The way out of the card, which is not the same way for every ending.
///
/// A rematch of a game that never started is not a thing to offer, so an abort
/// gets the way home instead, with the form there seeded from the terms of the
/// board that just failed, because "one more like that" is what the button
/// means. The home page is where the next game is chosen — a search, a lobby
/// row, a game of the player's own — so the button starts none of them; a Full
/// search asks for its screen, camera and microphone in the form's own Find an
/// opponent click (EG-764).
class _ResultActions extends ConsumerWidget {
  const _ResultActions({
    required this.gameId,
    required this.gameState,
    required this.outcome,
    required this.meIsOfferer,
    required this.onDismiss,
  });

  final String gameId;
  final GameState gameState;
  final _Outcome outcome;
  final bool meIsOfferer;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game;

    // Dismissing the card *is* revealing the analysis underneath it, so the
    // button that says so belongs in the row rather than trailing under it.
    final analyze = GameActionButton(
      label: l10n.result.analyze,
      icon: Icons.insights,
      isPrimary: false,
      onPressed: onDismiss,
    );

    if (outcome == .aborted && !gameState.isSpectator) {
      return Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Row(
          spacing: 12,
          children: [
            GameActionButton(
              label: l10n.result.findNewGame,
              icon: Icons.search,
              isPrimary: true,
              onPressed: () {
                final terms = gameState.lobbyGame;

                if (terms != null) {
                  ref.read(newGameDraftProvider.notifier).replace(terms);
                }

                const HomeRoute().go(context);
              },
            ),
          ],
        ),
      );
    }

    // An arena board is one pairing of a tournament and is not replayed: the
    // arena pairs both players again (GR-ROUND-09).
    final isArena = gameState.lobbyGame?.type == .tournament;

    // What a staked rematch would need that this player does not have.
    final block = watchRematchStakeBlock(ref, gameState);

    // The offerer of a *rematch* has nothing to do here but wait. The name
    // on the row may also be a draw or takeback offer the game ended over —
    // that one never blocks a rematch, on the server or here.
    if (gameState.isSpectator ||
        isArena ||
        (gameState.rematchOffered && meIsOfferer)) {
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          mainAxisSize: .min,
          spacing: 8,
          children: [
            // An offer standing with a balance that can no longer cover it
            // will be refused when the other player accepts; say so now.
            if (block != null && !isArena && !gameState.isSpectator)
              RematchStakeNotice(block: block),
            TextButton.icon(
              onPressed: onDismiss,
              icon: const Icon(Icons.insights, size: 18),
              label: Text(l10n.result.analyze),
              style: TextButton.styleFrom(foregroundColor: Palette.yellowSoft),
            ),
          ],
        ),
      );
    }

    final controller = gameControllerProvider(gameId).notifier;

    final secondary = gameState.rematchOffered
        ? GameActionButton(
            label: context.t.common.decline,
            icon: Icons.close,
            isPrimary: false,
            onPressed: () => ref.read(controller).declineRematch(),
          )
        : analyze;

    if (block != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Column(
          mainAxisSize: .min,
          spacing: 12,
          children: [
            RematchStakeNotice(block: block),
            Row(
              spacing: 12,
              children: [
                secondary,
                if (block case RematchShortOfStake(:final shortfall))
                  GameActionButton(
                    label: context.t.lobby.balanceCard.addFunds,
                    icon: Icons.add,
                    isPrimary: true,
                    onPressed: () => WalletDepositRoute(
                      amount: shortfall.amount.toDecimal().toDouble(),
                    ).push<void>(context),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    // A staked rematch puts the same stake up again, so the button says how
    // much (GR-SCORE-08); a free one is just a rematch.
    final stake = gameState.lobbyGame?.bet;

    final rematchLabel = stake == null || stake.isZero
        ? l10n.rematch
        : l10n.rematchWithStake(stake: formatMoneyNoTrailingZeroes(stake));

    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Row(
        spacing: 12,
        children: [
          secondary,
          GameActionButton(
            key: E2eKeys.gameRematch,
            label: rematchLabel,
            icon: Icons.refresh,
            isPrimary: true,
            onPressed: () => gameState.rematchOffered
                ? ref.read(controller).acceptRematch()
                : ref.read(controller).offerRematch(),
          ),
        ],
      ),
    );
  }
}

/// The finished board as a file, which the profile's history could already do
/// for a page of games and the board itself could not do for its own.
class _ShareLink extends HookConsumerWidget {
  const _ShareLink({required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBusy = useState(false);

    Future<void> download() async {
      final messenger = ScaffoldMessenger.of(context);
      final l10n = context.t.game.result;
      final id = gameState.id;

      if (id == null) return;

      isBusy.value = true;

      try {
        final export = await ref
            .read(gamesPgnProvider.notifier)
            .export(gameIds: [id], filename: pgnFilename(id));

        if (export.pgn.trim().isEmpty) {
          messenger.showSnackBar(SnackBar(content: Text(l10n.pgnEmpty)));
        }
      } on Object {
        // Every failure reads the same to the person pressing it: no file.
        messenger.showSnackBar(SnackBar(content: Text(l10n.pgnFailed)));
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return Opacity(
      opacity: isBusy.value ? 0.5 : 1,
      child: TextButton(
        onPressed: isBusy.value ? null : download,
        style: TextButton.styleFrom(foregroundColor: Palette.inkDim),
        child: Text(
          context.t.game.result.sharePgn,
          style: AppText.caption.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

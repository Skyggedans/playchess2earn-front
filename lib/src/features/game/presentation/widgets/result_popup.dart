import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/game_deadline.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/payout_breakdown.dart';

/// The game-over result, presented as a centered popup card over a blurred,
/// dimming scrim — outcome glyph, headline, the way it ended, the match score
/// and the rematch actions. Mirrors the "Game — Finished" mockup.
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
    final spectator = _gameState.isSpectator;
    final winner = _gameState.winnerSide;
    final isAborted = _gameState.status == .aborted;
    final isDraw = _gameState.status == .drawn;
    final won = !spectator && winner != null && winner == _gameState.ownSide;
    final lost = !spectator && winner != null && winner != _gameState.ownSide;

    final ratingDelta = spectator
        ? null
        : _gameState.ownSide == .white
        ? _gameState.whiteRatingDelta
        : _gameState.ownSide == .black
        ? _gameState.blackRatingDelta
        : null;

    final outcomeColor = won
        ? Palette.green
        : lost
        ? Palette.red
        : Palette.inkDim;

    final isForfeit = _gameState.status == .forfeited;

    final headline = isAborted
        ? l10n.gameAborted
        : isDraw
        ? l10n.draw
        : isForfeit && lost
        ? l10n.result.forfeitTitle
        : isForfeit && won
        ? l10n.result.abandonmentTitle
        : won
        ? l10n.result.youWon
        : lost
        ? l10n.result.youLost
        : winner != null
        ? l10n.sideIsVictorious(context: SideContext.values.byName(winner.name))
        : l10n.result.gameOver;

    final grace = _gameState.disconnectGrace;

    // A forfeit says what happened in its own words: the generic ending line
    // ("Black disconnected") doesn't explain the grace window that decided it.
    final forfeitNote = !isForfeit || grace == null
        ? null
        : lost
        ? l10n.result.forfeitSubtitle(grace: formatCountdown(grace))
        : l10n.result.opponentForfeitSubtitle(
            opponent:
                (_gameState.ownSide == .white
                    ? _gameState.blackPlayerNickname
                    : _gameState.whitePlayerNickname) ??
                '',
            grace: formatCountdown(grace),
          );

    // A page-level modal: blur + dim the whole page behind the card, which
    // scrolls/centres so it can't overflow on short viewports.
    return BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: ColoredBox(
        color: Palette.overlayScrim,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 34,
                      ),
                      decoration: BoxDecoration(
                        color: Palette.navy2,
                        border: Border.all(color: Palette.lineStrong),
                        borderRadius: AppRadii.brXl,
                      ),
                      child: Column(
                        mainAxisSize: .min,
                        children: [
                          Icon(
                            // A forfeit is not a trophy for the player who lost
                            // it — the mockup's bolt says "connection", which is
                            // what actually happened here.
                            isForfeit && lost ? Icons.bolt : Icons.emoji_events,
                            size: 56,
                            color: outcomeColor,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            headline,
                            textAlign: .center,
                            style: AppText.display.copyWith(fontSize: 38),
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
                          if (!isAborted) ...[
                            const SizedBox(height: 16),
                            Text(
                              '${_gameState.whitePlayerScore} – ${_gameState.blackPlayerScore}',
                              style: AppText.display.copyWith(
                                fontSize: 44,
                                color: outcomeColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                          if (!spectator &&
                              !isAborted &&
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
                          if (!spectator)
                            PayoutBreakdown(gameState: _gameState),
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
                          if (!spectator && !_meIsOfferer) ...[
                            const SizedBox(height: 22),
                            Row(
                              spacing: 12,
                              children: [
                                _PopupButton(
                                  label: l10n.rematch,
                                  icon: Icons.refresh,
                                  primary: true,
                                  onPressed: () => _gameState.rematchOffered
                                      ? ref
                                            .read(
                                              gameControllerProvider(
                                                _gameId,
                                              ).notifier,
                                            )
                                            .acceptRematch()
                                      : ref
                                            .read(
                                              gameControllerProvider(
                                                _gameId,
                                              ).notifier,
                                            )
                                            .offerRematch(),
                                ),
                                if (_gameState.rematchOffered)
                                  _PopupButton(
                                    label: context.t.common.decline,
                                    icon: Icons.close,
                                    primary: false,
                                    onPressed: () => ref
                                        .read(
                                          gameControllerProvider(
                                            _gameId,
                                          ).notifier,
                                        )
                                        .declineRematch(),
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 14),
                          TextButton.icon(
                            onPressed: _onDismiss,
                            icon: const Icon(Icons.insights, size: 18),
                            label: Text(context.t.analysis.viewAnalysis),
                            style: TextButton.styleFrom(
                              foregroundColor: Palette.yellowSoft,
                            ),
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
    );
  }
}

/// A full-width pill action used in [ResultPopup] — a gold gradient primary
/// or a ghost (raised panel) secondary, matching the mockup's `.btn` styles.
class _PopupButton extends StatelessWidget {
  const _PopupButton({
    required this._label,
    required this._icon,
    required this._primary,
    required this._onPressed,
  });

  final String _label;
  final IconData _icon;
  final bool _primary;
  final VoidCallback _onPressed;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadii.brMd,
        child: InkWell(
          onTap: _onPressed,
          borderRadius: AppRadii.brMd,
          child: Ink(
            decoration: _primary
                ? const BoxDecoration(
                    gradient: primaryGradient,
                    borderRadius: AppRadii.brMd,
                    boxShadow: primaryShadow,
                  )
                : BoxDecoration(
                    color: Palette.navy3,
                    borderRadius: AppRadii.brMd,
                    border: Border.all(color: Palette.line),
                  ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
              child: Row(
                mainAxisAlignment: .center,
                spacing: 9,
                children: [
                  Icon(
                    _icon,
                    size: 18,
                    color: _primary ? Palette.onPrimary : Palette.ink,
                  ),
                  Text(
                    _label,
                    style: AppText.actionStrong.copyWith(
                      color: _primary ? Palette.onPrimary : Palette.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

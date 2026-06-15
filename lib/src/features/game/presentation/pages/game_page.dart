import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

class GamePage extends StatelessWidget {
  const GamePage({super.key, required this.gameId});

  /// Fixed width of the left (video / bets) and right (history / chat) columns.
  /// Only the board between them is fluid.
  static const double _sideColumnWidth = 320;

  /// Extra breathing room on the left and right of the board.
  static const double _boardSidePadding = 16;

  final String gameId;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: .vertical,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .max,
          spacing: AppSpacing.gap,
          children: [
            InfoBar(gameId: gameId),
            Row(
              crossAxisAlignment: .start,
              mainAxisSize: .max,
              spacing: AppSpacing.gap,
              children: [
                SizedBox(
                  width: _sideColumnWidth,
                  child: DefaultTextStyle(
                    style: context.bodySmallTextStyle!.copyWith(
                      color: Colors.grey,
                    ),
                    child: Column(
                      spacing: AppSpacing.gap,
                      children: [
                        GameVideoPanel(gameId: gameId),
                        const SizedBox(
                          height: 300,
                          child: Placeholder(
                            child: SizedBox.expand(
                              child: Center(child: Text('Bets section')),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: _boardSidePadding,
                    ),
                    child: Stack(
                      children: [
                        Board(gameId: gameId),
                        Positioned.fill(child: _BoardOverlay(gameId: gameId)),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: _sideColumnWidth,
                  child: Column(
                    spacing: AppSpacing.gap,
                    children: [
                      // GameChatCard(
                      //   gameId: gameId,
                      // ),
                      GameHistoryCard(gameId: gameId),
                      DefaultTextStyle(
                        style: context.bodySmallTextStyle!.copyWith(
                          color: Colors.grey,
                        ),
                        child: const SizedBox(
                          height: 300,
                          child: Placeholder(
                            child: SizedBox.expand(
                              child: Center(child: Text('Chat section')),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BoardOverlay extends ConsumerWidget {
  const _BoardOverlay({required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(currentUserProvider);
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));
    final authUser = authUserAsync.value;

    // TODO: maybe create a provider for this?
    final meIsOfferer =
        authUser != null &&
        gameStateAsync.hasValue &&
        gameStateAsync.value != null &&
        gameStateAsync.requireValue.offerNickname == authUser.nickname;

    return gameStateAsync.maybeWhen(
      data: (gameState) => switch (gameState.status) {
        .aborted ||
        .drawn ||
        .finished ||
        .givenUp ||
        .timedOut ||
        .resigned => _ResultPopup(
          gameId: gameId,
          gameState: gameState,
          meIsOfferer: meIsOfferer,
        ),
        _ => const SizedBox.shrink(),
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

/// The game-over result, presented as a centered popup card over a blurred,
/// dimming scrim — outcome glyph, headline, the way it ended, the match score
/// and the rematch actions. Mirrors the "Game — Finished" mockup.
class _ResultPopup extends ConsumerWidget {
  const _ResultPopup({
    required this.gameId,
    required this.gameState,
    required this.meIsOfferer,
  });

  final String gameId;
  final GameState gameState;
  final bool meIsOfferer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game;
    final spectator = gameState.isSpectator;
    final winner = gameState.winnerSide;
    final isAborted = gameState.status == .aborted;
    final isDraw = gameState.status == .drawn;
    final won = !spectator && winner != null && winner == gameState.ownSide;
    final lost = !spectator && winner != null && winner != gameState.ownSide;

    final outcomeColor = won
        ? Palette.green
        : lost
        ? Palette.red
        : Palette.inkDim;

    final headline = isAborted
        ? l10n.gameAborted
        : isDraw
        ? l10n.draw
        : won
        ? l10n.result.youWon
        : lost
        ? l10n.result.youLost
        : winner != null
        ? l10n.sideIsVictorious(context: SideContext.values.byName(winner.name))
        : l10n.result.gameOver;

    return BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        color: Palette.overlayScrim,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 34),
            decoration: BoxDecoration(
              color: Palette.navy2,
              border: Border.all(color: Palette.lineStrong),
              borderRadius: AppRadii.brXl,
            ),
            child: Column(
              mainAxisSize: .min,
              children: [
                Icon(Icons.emoji_events, size: 56, color: outcomeColor),
                const SizedBox(height: 8),
                Text(
                  headline,
                  textAlign: .center,
                  style: AppText.display.copyWith(fontSize: 38),
                ),
                const SizedBox(height: 2),
                GameEndingText(gameState: gameState, style: AppText.caption),
                if (!isAborted) ...[
                  const SizedBox(height: 16),
                  Text(
                    '${gameState.whitePlayerScore} – ${gameState.blackPlayerScore}',
                    style: AppText.display.copyWith(
                      fontSize: 44,
                      color: outcomeColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                if (gameState.rematchOffered) ...[
                  const SizedBox(height: 14),
                  Text(
                    meIsOfferer ? l10n.rematchOfferSent : l10n.rematchOffered,
                    textAlign: .center,
                    style: AppText.caption.copyWith(color: Palette.yellowSoft),
                  ),
                ],
                if (!spectator && !meIsOfferer) ...[
                  const SizedBox(height: 22),
                  Row(
                    spacing: 12,
                    children: [
                      _PopupButton(
                        label: l10n.rematch,
                        icon: Icons.refresh,
                        primary: true,
                        onPressed: () => gameState.rematchOffered
                            ? ref
                                  .read(gameControllerProvider(gameId).notifier)
                                  .acceptRematch()
                            : ref
                                  .read(gameControllerProvider(gameId).notifier)
                                  .offerRematch(),
                      ),
                      if (gameState.rematchOffered)
                        _PopupButton(
                          label: context.t.common.decline,
                          icon: Icons.close,
                          primary: false,
                          onPressed: () => ref
                              .read(gameControllerProvider(gameId).notifier)
                              .declineRematch(),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A full-width pill action used in [_ResultPopup] — a gold gradient primary
/// or a ghost (raised panel) secondary, matching the mockup's `.btn` styles.
class _PopupButton extends StatelessWidget {
  const _PopupButton({
    required this.label,
    required this.icon,
    required this.primary,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool primary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadii.brMd,
        child: InkWell(
          onTap: onPressed,
          borderRadius: AppRadii.brMd,
          child: Ink(
            decoration: primary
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
                    icon,
                    size: 18,
                    color: primary ? Palette.onPrimary : Palette.ink,
                  ),
                  Text(
                    label,
                    style: AppText.actionStrong.copyWith(
                      color: primary ? Palette.onPrimary : Palette.ink,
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

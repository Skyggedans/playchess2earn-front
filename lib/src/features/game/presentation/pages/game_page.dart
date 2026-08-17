import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/router.dart';
import 'package:playchess2earn/src/core/network/api/not_found.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/game_connection.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/game_deadline.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/payout_breakdown.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// Terminal statuses where the post-game analysis replaces the live side rail.
const _finishedStatuses = <GameStatus>{
  GameStatus.aborted,
  GameStatus.drawn,
  GameStatus.finished,
  GameStatus.forfeited,
  GameStatus.resigned,
  GameStatus.timedOut,
};

bool _isFinished(GameStatus? status) => _finishedStatuses.contains(status);

/// The game page lays out into three responsive tiers, mirroring the improved
/// mockup's breakpoints:
///
/// * **desktop** (`> 1024`): a three-column grid (video/waiting · board ·
///   history/chat), the content capped to the same width as the home page so a
///   maximised browser doesn't stretch the board edge-to-edge.
/// * **tablet** (`701–1024`): board on the left, a single side rail on the right
///   (chat, video, waiting/spectators).
/// * **mobile** (`≤ 700`): one stacked column.
class GamePage extends ConsumerWidget {
  const GamePage({super.key, required this._gameId});

  /// Per-tier content cap + horizontal padding. Desktop reuses the shared
  /// [AppLayout] content tokens (matching the home page); the narrower tiers
  /// follow the mockup.
  static const double _tabletMaxWidth = 1000;
  static const double _tabletPadding = 16;
  static const double _mobileMaxWidth = 620;
  static const double _mobilePadding = 10;

  /// Width of the desktop side columns and the tablet side rail.
  static const double _leftColumnWidth = 298;
  static const double _rightColumnWidth = 320;
  static const double _railWidth = 340;

  /// Largest board edge on the tablet tier, matching the mockup.
  static const double _tabletBoardMax = 560;

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(gameStateFeedProvider(_gameId));

    // A non-existent game id 404s when its lobby record loads — bounce to the
    // global not-found page instead of holding on a board that never arrives.
    if (isNotFoundError(feed.error)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) const NotFoundRoute().go(context);
      });

      return const SizedBox.shrink();
    }

    // An error that is not a 404 must not read as "still loading". The feed
    // decodes the whole lobby, so one unrecognised enum value on the wire —
    // GameType.TOURNAMENT was missing here for the life of the arena — throws,
    // never emits, and leaves the page on a spinner that never resolves. The
    // same shape would appear for any transport or decode failure, which is
    // exactly the case where a person needs to be told rather than left waiting.
    if (feed.hasError && !feed.hasValue) {
      return _GameUnavailable(onRetry: () => ref.invalidate(gameStateFeedProvider(_gameId)));
    }

    // Until the first game state arrives, hold on a single page loader rather
    // than the full board skeleton with its many sub-spinners — so a
    // non-existent game never flashes an empty table before bouncing to /404,
    // and a real game's initial load reads as one clean spinner.
    if (!feed.hasValue) {
      return const _GameLoading();
    }

    final status = feed.requireValue.status;

    // While the table is open, the side rails swap to the pre-game layout: the
    // waiting room replaces the spectators panel, and the (still empty) move
    // history is hidden so only the chat remains.
    final isWaiting = status == GameStatus.waitingForOpponent;

    // Once the game ends the side rail switches to the post-game analysis
    // (result, advantage graph, analysed moves, accuracy).
    final isFinished = _isFinished(status);

    // Anchor the popup-dismissed state on the stable page element so it isn't
    // disposed (and the popup re-shown) when a breakpoint change rebuilds the
    // board into a different layout subtree.
    ref.watch(resultPopupDismissedProvider(_gameId));

    final width = MediaQuery.sizeOf(context).width;

    final Widget body;

    // The mobile tier owns its own scroll + a pinned bottom tab bar, so it isn't
    // wrapped in the shared scroll view.
    if (width <= AppBreakpoints.mobile) {
      body = _MobileLayout(
        gameId: _gameId,
        isWaiting: isWaiting,
        isFinished: isFinished,
      );
    } else {
      final (
        double maxWidth,
        double hPadding,
        Widget layout,
      ) = width > AppBreakpoints.tablet
          ? (
              AppLayout.contentMaxWidth,
              AppLayout.contentSidePadding,
              _DesktopLayout(
                gameId: _gameId,
                isWaiting: isWaiting,
                isFinished: isFinished,
              ),
            )
          : (
              _tabletMaxWidth,
              _tabletPadding,
              _TabletLayout(
                gameId: _gameId,
                isWaiting: isWaiting,
                isFinished: isFinished,
              ),
            );

      body = SingleChildScrollView(
        scrollDirection: .vertical,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                hPadding,
                AppSpacing.page,
                hPadding,
                AppLayout.contentBottomPadding,
              ),
              child: layout,
            ),
          ),
        ),
      );
    }

    // The game-over result is a page-level modal layered over the whole page
    // (not just the board), so it dims everything behind it until dismissed.
    return Stack(
      children: [
        body,
        if (isFinished) Positioned.fill(child: _ResultOverlay(gameId: _gameId)),
      ],
    );
  }
}

/// The info bar plus the connection notices that sit under it: this player's
/// own "back online" note, and the opponent-offline strip. One child so each
/// notice can supply its own spacing — sitting in the tier's `Column` they
/// would leave a gap while hidden.
class _InfoBarSection extends StatelessWidget {
  const _InfoBarSection({required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        InfoBarBlock(gameId: _gameId),
        ConnectionRestoredBanner(gameId: _gameId),
        OpponentOfflineBanner(gameId: _gameId),
      ],
    );
  }
}

/// The board with its pre-game / result overlay — shared by every tier.
class _Board extends StatelessWidget {
  const _Board({required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        BoardBlock(gameId: _gameId),
        Positioned.fill(child: _BoardOverlay(gameId: _gameId)),
      ],
    );
  }
}

/// The single, centered spinner shown while the game's first state is still in
/// flight — replacing the full board skeleton so an unknown game id can't flash
/// an empty table on its way to /404.
/// Shown when the game state cannot be loaded at all — as opposed to being
/// slow. Offers a retry rather than an explanation, because the causes (a
/// dropped socket, a payload this build cannot decode) are not things the
/// person can act on differently.
class _GameUnavailable extends StatelessWidget {
  const _GameUnavailable({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: .min,
        children: [
          Text(context.t.game.unavailable, style: AppText.bodyDim),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onRetry,
            child: Text(context.t.game.retry),
          ),
        ],
      ),
    );
  }
}

class _GameLoading extends StatelessWidget {
  const _GameLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: 34,
        height: 34,
        child: CircularProgressIndicator(strokeWidth: 3, color: Palette.yellow),
      ),
    );
  }
}

class _DesktopLayout extends StatelessWidget {
  const _DesktopLayout({
    required this.gameId,
    required this.isWaiting,
    required this.isFinished,
  });

  final String gameId;
  final bool isWaiting;
  final bool isFinished;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.gap,
      children: [
        _InfoBarSection(gameId: gameId),
        Row(
          crossAxisAlignment: .start,
          spacing: AppSpacing.gap,
          children: [
            SizedBox(
              width: GamePage._leftColumnWidth,
              child: Column(
                spacing: AppSpacing.gap,
                children: [
                  VideoBlock(gameId: gameId),
                  if (isWaiting)
                    WaitingRoomBlock(gameId: gameId)
                  else
                    SpectatorsBlock(gameId: gameId),
                ],
              ),
            ),
            Expanded(child: _Board(gameId: gameId)),
            SizedBox(
              width: GamePage._rightColumnWidth,
              child: Column(
                spacing: AppSpacing.gap,
                children: [
                  if (isFinished)
                    AnalysisBlock(gameId: gameId)
                  else ...[
                    if (!isWaiting) HistoryBlock(gameId: gameId),
                    ChatBlock(gameId: gameId),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TabletLayout extends StatelessWidget {
  const _TabletLayout({
    required this.gameId,
    required this.isWaiting,
    required this.isFinished,
  });

  final String gameId;
  final bool isWaiting;
  final bool isFinished;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.gap,
      children: [
        _InfoBarSection(gameId: gameId),
        Row(
          crossAxisAlignment: .start,
          spacing: AppSpacing.gap,
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: GamePage._tabletBoardMax,
                  ),
                  child: _Board(gameId: gameId),
                ),
              ),
            ),
            SizedBox(
              width: GamePage._railWidth,
              // No standalone video panel here — in the compact tiers the camera
              // tiles live inside the info bar (the mockup's MGameHeader); the
              // desktop-only VideoBlock stays on the desktop tier.
              child: Column(
                spacing: AppSpacing.gap,
                children: [
                  if (isFinished) AnalysisBlock(gameId: gameId),
                  ChatBlock(gameId: gameId),
                  if (!isWaiting && !isFinished) HistoryBlock(gameId: gameId),
                  if (isWaiting)
                    WaitingRoomBlock(gameId: gameId)
                  else if (!isFinished)
                    SpectatorsBlock(gameId: gameId),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

enum _MobileTab { game, chat }

/// The phone tier: one section at a time (board vs chat), chosen from a pinned
/// bottom tab bar — the mockup's `.mtabs`. The standalone video panel is gone;
/// the camera tiles live inside the info bar (the mockup's MGameHeader).
class _MobileLayout extends HookWidget {
  const _MobileLayout({
    required this.gameId,
    required this.isWaiting,
    required this.isFinished,
  });

  final String gameId;
  final bool isWaiting;
  final bool isFinished;

  @override
  Widget build(BuildContext context) {
    final tab = useState(_MobileTab.game);

    final section = switch (tab.value) {
      _MobileTab.game => Column(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.gap,
        children: [
          _InfoBarSection(gameId: gameId),
          _Board(gameId: gameId),
          if (isFinished)
            AnalysisBlock(gameId: gameId)
          else if (isWaiting)
            WaitingRoomBlock(gameId: gameId)
          else
            SpectatorsBlock(gameId: gameId),
        ],
      ),
      _MobileTab.chat => Column(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.gap,
        children: [
          ChatBlock(gameId: gameId),
          if (!isWaiting && !isFinished) HistoryBlock(gameId: gameId),
        ],
      ),
    };

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: GamePage._mobileMaxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    GamePage._mobilePadding,
                    AppSpacing.page,
                    GamePage._mobilePadding,
                    AppSpacing.page,
                  ),
                  child: section,
                ),
              ),
            ),
          ),
        ),
        _MobileTabBar(
          active: tab.value,
          onChanged: (value) => tab.value = value,
        ),
      ],
    );
  }
}

class _MobileTabBar extends StatelessWidget {
  const _MobileTabBar({required this.active, required this.onChanged});

  final _MobileTab active;
  final ValueChanged<_MobileTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.tabs;

    return Container(
      decoration: const BoxDecoration(
        color: Palette.navy1,
        border: Border(top: BorderSide(color: Palette.lineStrong)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: _MobileTabButton(
                  icon: Icons.grid_view_rounded,
                  label: l10n.game,
                  isSelected: active == _MobileTab.game,
                  onTap: () => onChanged(_MobileTab.game),
                ),
              ),
              Expanded(
                child: _MobileTabButton(
                  icon: Icons.chat_bubble_outline,
                  label: l10n.chat,
                  isSelected: active == _MobileTab.chat,
                  onTap: () => onChanged(_MobileTab.chat),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileTabButton extends StatelessWidget {
  const _MobileTabButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? Palette.yellow : Palette.inkFaint;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.brSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: .min,
          spacing: 3,
          children: [
            Icon(icon, size: 24, color: color),
            Text(
              label,
              style: AppText.label.copyWith(
                fontSize: 11,
                letterSpacing: 0,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Board-bound scrims: the pre-game "waiting for opponent" cover, and the
/// connection-lost cover while this player's realtime session is down. The
/// game-over result is a page-level modal ([_ResultOverlay]), not a board
/// overlay, so it can dim the whole page rather than just the board.
class _BoardOverlay extends ConsumerWidget {
  const _BoardOverlay({required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;
    final status = gameState?.status;

    if (status == GameStatus.waitingForOpponent) {
      return const _WaitingOverlay();
    }

    final isOnline = ref.watch(gameConnectionProvider(_gameId)).isOnline;

    // Only a player in a running game is on a deadline; a spectator losing
    // their connection has nothing at stake.
    final isAtRisk =
        gameState != null &&
        !gameState.isSpectator &&
        !_isFinished(status) &&
        status != null;

    return !isOnline && isAtRisk
        ? ConnectionLostOverlay(gameId: _gameId, gameState: gameState)
        : const SizedBox.shrink();
  }
}

/// The page-level game-over modal: dims and blurs the whole page (top bar
/// excluded — it lives above the page) behind the centered result card. Shown
/// until dismissed, after which the inline analysis underneath is revealed.
class _ResultOverlay extends ConsumerWidget {
  const _ResultOverlay({required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(currentUserProvider).value;
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;

    if (gameState == null || !_isFinished(gameState.status)) {
      return const SizedBox.shrink();
    }

    if (ref.watch(resultPopupDismissedProvider(_gameId))) {
      return const SizedBox.shrink();
    }

    final meIsOfferer =
        authUser != null && gameState.offerNickname == authUser.nickname;

    // Opaque barrier — absorbs pointer events so the page behind the modal
    // can't be interacted with until the popup is dismissed.
    return GestureDetector(
      behavior: .opaque,
      child: _ResultPopup(
        gameId: _gameId,
        gameState: gameState,
        meIsOfferer: meIsOfferer,
        onDismiss: () =>
            ref.read(resultPopupDismissedProvider(_gameId).notifier).dismiss(),
      ),
    );
  }
}

/// The pre-game board scrim: a dimmed, blurred cover over the locked board with
/// a spinner and a short note that play begins once both players are ready.
/// Mirrors the "Waiting for opponent to join…" overlay in the mockup.
class _WaitingOverlay extends StatelessWidget {
  const _WaitingOverlay();

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.boardWaiting;

    return ClipRRect(
      borderRadius: AppRadii.brLg,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.all(24),
          color: Palette.overlayScrim,
          child: Column(
            mainAxisSize: .min,
            spacing: 12,
            children: [
              const SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Palette.yellow,
                ),
              ),
              Text(
                l10n.title,
                textAlign: .center,
                style: AppText.display.copyWith(fontSize: 22),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  l10n.subtitle,
                  textAlign: .center,
                  style: AppText.caption.copyWith(
                    color: Palette.inkDim,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The game-over result, presented as a centered popup card over a blurred,
/// dimming scrim — outcome glyph, headline, the way it ended, the match score
/// and the rematch actions. Mirrors the "Game — Finished" mockup.
class _ResultPopup extends ConsumerWidget {
  const _ResultPopup({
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
                          if (!spectator && !isAborted)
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

/// A full-width pill action used in [_ResultPopup] — a gold gradient primary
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

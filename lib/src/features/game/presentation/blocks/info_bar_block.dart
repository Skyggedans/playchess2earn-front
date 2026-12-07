import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/game/application/game_connection.dart';
import 'package:playchess2earn/src/features/game/application/game_layout_controller.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/clock/low_time.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/video_block.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/analysis_board_position.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/game_enum_extensions.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/game_state_extensions.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_controls.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/head_to_head_anchor.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_rating_icon.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_variant_icon.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/piece_icon.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/rematch_control.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/seat_metrics.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/seat_order.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/turn_highlight.dart';
import 'package:playchess2earn/src/features/recording/integration/media_adapter.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/follows.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// The width at which the wide bar can carry the whole audience strip.
///
/// The players zone is what makes this a rung rather than a preference: its
/// clocks, centre badge and controls do not shrink, so on anything narrower the
/// extra tiles push the plaques past the edge. Below it the bar keeps the
/// spectator count alone, exactly as it always did — and nothing is lost, since
/// the compact bar carries the full strip on a row of its own.
const double _statsRoomyWidth = 1480;

enum _Phase { waiting, live, finished }

/// The game's phase in words — "reconnecting…" while this player's realtime
/// session is down, since nothing else on the bar explains why the board went
/// dark.
String _statusText(
  BuildContext context,
  WidgetRef ref,
  GameState gameState,
  _Phase phase,
) {
  final l10n = context.t.game.infoBar;
  final gameId = gameState.id;

  final isOffline =
      gameId != null &&
      !gameState.isSpectator &&
      !ref.watch(gameConnectionProvider(gameId)).isOnline;

  if (phase == .live && isOffline) return l10n.reconnecting;

  final ownSide = gameState.ownSide;

  final isOpponentOffline =
      gameId != null &&
      ownSide != null &&
      !gameState.isSpectator &&
      ref
              .watch(gamePresenceFeedProvider(gameId))
              .value
              ?.isOnline(ownSide.opposite) ==
          false;

  if (phase == .live && isOpponentOffline) return l10n.opponentOffline;

  // A spectator is not playing this game, and the bar telling them they are is
  // the only place in the product that gets their role wrong.
  if (phase == .live && gameState.isSpectator) return l10n.watchingLive;

  return switch (phase) {
    .waiting => l10n.waiting,
    .live => l10n.playingNow,
    .finished => l10n.finished,
  };
}

_Phase _phaseOf(GameState gameState) => switch (gameState.status) {
  .waitingForOpponent => .waiting,
  .aborted ||
  .drawn ||
  .finished ||
  .timedOut ||
  .resigned ||
  .forfeited => .finished,
  _ => .live,
};

/// The game page's top panel: game meta, players with clocks and controls,
/// and the audience stats.
class InfoBarBlock extends ConsumerWidget {
  const InfoBarBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(_gameId));

    return gameStateAsync.maybeWhen(
      data: (gameState) => _Bar(gameId: _gameId, gameState: gameState),
      orElse: () => const SizedBox(
        height: 100,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this._gameId, required this._gameState});

  final String _gameId;
  final GameState _gameState;

  @override
  Widget build(BuildContext context) {
    final phase = _phaseOf(_gameState);
    final width = MediaQuery.sizeOf(context).width;
    // Below the wide rung the bar restacks into the mockup's MGameHeader: a
    // meta row with the recording state, then — stacked — the players with
    // the score between them (EG-799). It follows the page tier — same rung, same window — because the single
    // wide bar only fits beside the desktop grid.
    final isCompact = width <= Breakpoints.wide;

    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.navy3, Palette.navy2],
        ),
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: isCompact
          ? _CompactBar(gameId: _gameId, gameState: _gameState, phase: phase)
          // Wide: meta and stats size to content; the players zone takes the
          // remaining width so the plates have room and nicknames don't squeeze.
          : Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                spacing: 14,
                children: [
                  _MetaZone(gameState: _gameState, phase: phase),
                  Expanded(
                    child: _PlayersZone(
                      gameId: _gameId,
                      gameState: _gameState,
                      phase: phase,
                    ),
                  ),
                  _StatsZone(
                    gameId: _gameId,
                    gameState: _gameState,
                    isRoomy: width >= _statsRoomyWidth,
                  ),
                ],
              ),
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Compact bar — the mockup's MGameHeader, in two rows at most
// ---------------------------------------------------------------------------

/// The info bar restacked for compact tiers: a meta + recording row — with the
/// audience as chips on a tablet — and, when the players are stacked in it, a
/// row of them with inline camera tiles, clocks and captures, the score
/// between them. A small phone keeps the captures and the score on a third
/// row, and a phone the audience on a last one.
class _CompactBar extends ConsumerWidget {
  const _CompactBar({
    required this._gameId,
    required this._gameState,
    required this._phase,
  });

  final String _gameId;
  final GameState _gameState;
  final _Phase _phase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Local feed visibility — hiding stops the tiles rendering on this screen
    // while recording and publishing keep running. Shared with the tiles that
    // hug the board on a phone, which sit outside this bar.
    final isHidden = ref.watch(videoHiddenProvider(_gameId));
    final width = MediaQuery.sizeOf(context).width;

    // Stacked seats the players in the bar; split hugs them around the board
    // (see [BoardPlayerStrip]), and the bar keeps only its top row — drawing
    // them here as well would show both players twice. The same choice the
    // page makes, from the same window, so the two cannot disagree.
    final layout = resolveCompactLayout(
      ref.watch(gameLayoutControllerProvider),
    );

    // Whether spectators may see this player, for the switch beside Hide. Read
    // only where the switch is drawn — a player's recorded game, once it is
    // under way — so a spectator or an unrecorded game never loads a choice.
    final hasSpectatorSwitch =
        !_gameState.isSpectator &&
        _gameState.lobbyGame!.recordable &&
        _phase != .waiting;

    final isVisibleToSpectators = hasSpectatorSwitch
        ? ref.watch(spectatorAccessProvider(_gameId))
        : null;

    return _CompactRows(
      gameId: _gameId,
      gameState: _gameState,
      phase: _phase,
      isHidden: isHidden,
      isVisibleToSpectators: isVisibleToSpectators,
      isScreenCapable: ref.watch(isScreenCaptureSupportedProvider),
      hasPlayerRows: layout == .stacked,
      metrics: SeatMetrics.of(width),
      // The bar seats the players as the board does: the one across from the
      // viewer on the left, the viewer on the right.
      seats: seatsFor(
        own: _gameState.isSpectator ? null : _gameState.ownSide,
        isFlipped: ref.watch(boardFlippedProvider(_gameId)),
      ),
      onToggleHidden: () =>
          ref.read(videoHiddenProvider(_gameId).notifier).toggle(),
      // Resolved on tap rather than captured here: the provider is
      // autoDispose, and a tear-off taken at build time goes stale the moment
      // the board watching it is rebuilt, as the move card's flip found out.
      onFlip: () => ref.read(boardFlippedProvider(_gameId).notifier).toggle(),
      // Resolved on tap too, and from the choice as it stands then rather
      // than as this build saw it.
      onToggleSpectators: () => ref
          .read(spectatorAccessProvider(_gameId).notifier)
          .set(isVisible: !ref.read(spectatorAccessProvider(_gameId))),
    );
  }
}

/// The rows themselves, once the bar knows how much room it has.
class _CompactRows extends StatelessWidget {
  const _CompactRows({
    required this._gameId,
    required this._gameState,
    required this._phase,
    required this._isHidden,
    required this._isVisibleToSpectators,
    required this._isScreenCapable,
    required this._hasPlayerRows,
    required this._metrics,
    required this._seats,
    required this._onToggleHidden,
    required this._onFlip,
    required this._onToggleSpectators,
  });

  final String _gameId;
  final GameState _gameState;
  final _Phase _phase;
  final bool _isHidden;

  /// Whether spectators may see this player; null where the bar draws no
  /// switch for it — for a spectator, an unrecorded game, or one not started.
  final bool? _isVisibleToSpectators;

  /// Whether this device shares a screen in a Full game, so the recording
  /// chip draws that channel too.
  final bool _isScreenCapable;

  /// Whether the players sit in the bar (stacked) rather than around the
  /// board (split).
  final bool _hasPlayerRows;

  final SeatMetrics _metrics;
  final Seats _seats;
  final VoidCallback _onToggleHidden;

  /// Turns the board around. On this tier there is nowhere else to do it: the
  /// move card that carries the wide layout's flip is not mounted, and the
  /// move bar that replaces it is gone once the game ends (EG-568).
  final VoidCallback _onFlip;

  /// Lets spectators see this player, or stops them, for this game.
  final VoidCallback _onToggleSpectators;

  /// The player across the board, whose camera is news to this one; none for
  /// a spectator, who has no opponent.
  String? get _opponentNickname {
    final game = _gameState.lobbyGame!;

    return switch (_gameState.isSpectator ? null : _gameState.ownSide) {
      .white => game.blackPlayer?.nickname,
      .black => game.whitePlayer?.nickname,
      null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final game = _gameState.lobbyGame!;
    final isWaiting = _phase == .waiting;
    final hasPlayerRows = _hasPlayerRows;
    final width = MediaQuery.sizeOf(context).width;
    final isTinyPhone = width <= Breakpoints.tinyPhone;

    // A tablet's bar is one row of meta and small chips, with the players at
    // the board or in one row under it (EG-799). A phone has no width for the
    // chips beside its buttons and keeps the audience on a row of its own.
    final isPhone = width <= Breakpoints.phone;

    // The score between the two plates, and each plate's captures on it,
    // wherever the plates have the room — so the stacked bar is two rows. Half
    // a small phone's bar does not, and keeps the captures row under them.
    final hasInlineScore = !_metrics.isTight;

    // The gold of the plate to move, over the row's padding short of the
    // bar's edge and of the divider between the plates.
    final turnBleed = EdgeInsets.symmetric(
      horizontal: _metrics.isTight ? 3 : 5,
      vertical: _metrics.isTight ? 5 : 6,
    );

    final recChip = RecModeChip(
      key: E2eKeys.gameRecChip,
      isOn: game.recordable,
      isScreenCapable: _isScreenCapable,
      isLive: isBeingRecorded(_gameState),
    );

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        // Row 1 — game meta + recording status.
        Padding(
          padding: const EdgeInsets.fromLTRB(11, 8, 11, 8),
          child: Row(
            // The smallest phones close the gaps rather than drop a control:
            // the row carries the variant, the meta, the recording chip and
            // the two buttons, and at 320px nine-pixel gaps are what the chip
            // runs out of room by (EG-568).
            spacing: isTinyPhone ? 5 : 9,
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Palette.navyPanel,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: GameVariantIcon(
                  variant: game.variant,
                  size: 15,
                  color: Palette.yellow,
                ),
              ),
              Expanded(
                child: _CompactMeta(gameState: _gameState, phase: _phase),
              ),
              // A tablet's chip is as wide as its glyphs and word, not half
              // the bar: stretched, it read as an empty text field.
              if (isPhone)
                Expanded(child: recChip)
              else
                SizedBox(
                  width: _recChipWidth(
                    isScreenCapable: _isScreenCapable,
                    isLive: game.recordable && isBeingRecorded(_gameState),
                  ),
                  child: recChip,
                ),
              if (!isPhone)
                _AudienceChips(gameId: _gameId, gameState: _gameState),
              // One cluster rather than two children of the meta row: the
              // row's own 9px gaps are what a 320px phone cannot spare, and
              // the two buttons sit closer to each other than to the chip.
              Row(
                mainAxisSize: .min,
                spacing: 4,
                children: [
                  _FlipButton(onTap: _onFlip),
                  if (game.recordable && !isWaiting)
                    // The screen glyph's room on the smallest phones comes
                    // from Hide's word, which moves into its tooltip.
                    _HideButton(
                      isHidden: _isHidden,
                      hasLabel: !isTinyPhone,
                      onTap: _onToggleHidden,
                    ),
                  // Its room on phones comes from Hide's word on the
                  // narrowest, and from the chip's glyphs closing up.
                  if (_isVisibleToSpectators case final isVisible?)
                    _SpectatorsButton(
                      isVisible: isVisible,
                      onTap: _onToggleSpectators,
                    ),
                ],
              ),
            ],
          ),
        ),
        if (game.recordable && !isWaiting)
          if (_opponentNickname case final opponent?)
            VoiceNote(gameId: _gameId, peerNickname: opponent),
        // One media note at a time, as the mockup has it: once this viewer
        // hid the feeds, what the opponent's camera does is not news.
        if (game.recordable && !isWaiting)
          if (_isHidden)
            const VideoHiddenNote()
          else if (_opponentNickname case final opponent?)
            OpponentCameraNote(gameId: _gameId, nickname: opponent),
        if (hasPlayerRows) ...[
          const Divider(height: 1, color: Palette.line),
          // Row 2 — players with inline camera tiles and clocks.
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: _metrics.isTight ? 4 : 6,
              vertical: _metrics.isTight ? 7 : 8,
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: .stretch,
                children: [
                  Expanded(
                    child: _CompactPlayer(
                      gameId: _gameId,
                      gameState: _gameState,
                      phase: _phase,
                      side: _seats.top,
                      hidden: _isHidden,
                      metrics: _metrics,
                      hasCaptures: hasInlineScore,
                      turnBleed: turnBleed,
                    ),
                  ),
                  if (hasInlineScore)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Center(
                        child: _ScoreChip(
                          gameId: _gameId,
                          gameState: _gameState,
                          isFinished: _phase == .finished,
                        ),
                      ),
                    )
                  else
                    const VerticalDivider(
                      width: 9,
                      thickness: 1,
                      indent: 3,
                      endIndent: 3,
                      color: Palette.line,
                    ),
                  Expanded(
                    child: _CompactPlayer(
                      gameId: _gameId,
                      gameState: _gameState,
                      phase: _phase,
                      side: _seats.bottom,
                      hidden: _isHidden,
                      metrics: _metrics,
                      hasCaptures: hasInlineScore,
                      turnBleed: turnBleed,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        // A closed table has nothing left to cancel: the server refuses it.
        if (isWaiting &&
            !_gameState.isSpectator &&
            !_gameState.isClosedTable) ...[
          const Divider(height: 1, color: Palette.line),
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 8, 11, 9),
            child: _CancelTableButton(gameId: _gameId),
          ),
        ],
        if (!isWaiting && hasPlayerRows && !hasInlineScore) ...[
          const Divider(height: 1, color: Palette.line),
          // Row 3 — captured material + score, on a small phone.
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 7, 11, 7),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: .scaleDown,
                      alignment: Alignment.centerLeft,
                      child: _CapturedRow(
                        gameState: _gameState,
                        side: _seats.top,
                        right: false,
                      ),
                    ),
                  ),
                ),
                _ScoreChip(
                  gameId: _gameId,
                  gameState: _gameState,
                  isFinished: _phase == .finished,
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: .scaleDown,
                      alignment: Alignment.centerRight,
                      child: _CapturedRow(
                        gameState: _gameState,
                        side: _seats.bottom,
                        right: true,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        // The audience stats on a phone, whose top row has no room for the
        // chips a tablet carries there. Last, so the board keeps the top of
        // the screen.
        if (isPhone) ...[
          const Divider(height: 1, color: Palette.line),
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 7, 11, 8),
            child: Center(
              child: FittedBox(
                fit: .scaleDown,
                child: _StatsZone(gameId: _gameId, gameState: _gameState),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The width of a tablet's recording chip: its glyphs and the word beside
/// them — On, Off, or REC while egress writes — plus the chip's own padding
/// and border. See [RecModeChip] for the room each label needs.
double _recChipWidth({required bool isScreenCapable, required bool isLive}) =>
    (isLive ? 132 : 112) + (isScreenCapable ? 21 : 0);

/// The audience as a tablet's bar carries it: the pot, the spectators and the
/// followers as small chips in its top row, each a glyph and a number with the
/// word in its tooltip — where they used to take a whole row (EG-799).
class _AudienceChips extends ConsumerWidget {
  const _AudienceChips({required this._gameId, required this._gameState});

  final String _gameId;
  final GameState _gameState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.infoBar;
    final stake = _gameState.lobbyGame?.bet;
    final hasStake = stake != null && !stake.isZero;

    final spectatorCount =
        ref.watch(spectatorsFeedProvider(_gameId)).value?.viewers ?? 0;

    return Row(
      mainAxisSize: .min,
      spacing: 6,
      children: [
        if (hasStake)
          _AudienceChip(
            tooltip:
                '${l10n.prizePool} · '
                '${l10n.stakeEach(amount: formatMoneyNoTrailingZeroes(stake))}',
            value: formatMoneyNoTrailingZeroes(
              _winnerTakes(stake, _gameState.settlementRakeBps),
            ),
            leading: const Coin(size: 12, color: Palette.yellow),
          ),
        _AudienceChip(
          tooltip: l10n.spectators,
          value: spectatorCount.toString(),
          leading: const Icon(Icons.group, size: 13, color: Palette.yellow),
        ),
        _AudienceChip(
          tooltip: l10n.followers,
          value: _followersTotal(ref, _gameState),
          leading: const Icon(
            Icons.person_outline,
            size: 13,
            color: Palette.yellow,
          ),
        ),
      ],
    );
  }
}

class _AudienceChip extends StatelessWidget {
  const _AudienceChip({
    required this._tooltip,
    required this._value,
    required this._leading,
  });

  final String _tooltip;
  final String _value;
  final Widget _leading;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: _tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: Palette.line),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: .min,
          spacing: 4,
          children: [
            _leading,
            Text(
              _value,
              style: AppText.label.copyWith(
                fontSize: 11,
                letterSpacing: 0,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The game mode line for the compact bar: `variant · time` over
/// `rating · status`, each ellipsized.
class _CompactMeta extends ConsumerWidget {
  const _CompactMeta({required this._gameState, required this._phase});

  final GameState _gameState;
  final _Phase _phase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.infoBar;
    final game = _gameState.lobbyGame!;

    final timeText = game.timeLimit == .limited
        ? l10n.timeControl(
            minutes: formatDurationInFractionalMins(game.time),
            seconds: game.timeIncrement.inSeconds,
          )
        : l10n.noLimit;

    final ratingText = game.rating == .rated ? l10n.rated : l10n.casual;
    final statusText = _statusText(context, ref, _gameState, _phase);

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        Text(
          '${game.variant.label(context)} · $timeText',
          maxLines: 1,
          overflow: .ellipsis,
          style: AppText.captionStrong,
        ),
        Text(
          '$ratingText · $statusText',
          maxLines: 1,
          overflow: .ellipsis,
          style: AppText.statusLabel.copyWith(color: Palette.inkDim),
        ),
      ],
    );
  }
}

/// One player in the compact players row: camera tile · name + rating/tag ·
/// inline clock.
class _CompactPlayer extends StatelessWidget {
  const _CompactPlayer({
    required this._gameId,
    required this._gameState,
    required this._phase,
    required this._side,
    required this._hidden,
    required this._metrics,
    this._hasCaptures = false,
    this._hasScoreChip = false,
    this._turnBleed = EdgeInsets.zero,
  });

  final String _gameId;
  final GameState _gameState;
  final _Phase _phase;
  final GameSide _side;
  final bool _hidden;

  /// How far the gold of the player to move reaches past the plate, into
  /// the padding around it (see [TurnSurface]).
  final EdgeInsets _turnBleed;

  /// Tile, badge and clock sizes for this tier.
  final SeatMetrics _metrics;

  /// Whether the series score and its head-to-head record sit on this plate:
  /// the opponent's strip on a phone, where the bar's own chip is not drawn.
  final bool _hasScoreChip;

  /// Whether the captured material rides on the plate: hugging
  /// the board, where the bar rows that carry them are not on screen, and in
  /// a stacked bar with the room, which has no captures row under the plates.
  final bool _hasCaptures;

  @override
  Widget build(BuildContext context) {
    final game = _gameState.lobbyGame!;
    final player = _side == .white ? game.whitePlayer : game.blackPlayer;
    final active = _phase == .live && _gameState.currentSide == _side;
    final won = _phase == .finished && _gameState.winnerSide == _side;
    final tileSize = _metrics.tileSize;
    final isOwn = !_gameState.isSpectator && _gameState.ownSide == _side;

    // Two plates side by side in a small phone's bar (the stacked layout).
    final isCramped = _metrics.isTight && !_hasCaptures;

    if (player == null) {
      final l10n = context.t.game.infoBar;

      return Row(
        spacing: 6,
        children: [
          _CompactWaitingTile(size: tileSize),
          Expanded(
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .start,
              children: [
                Text(
                  l10n.waitingForOpponent,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: AppText.captionStrong.copyWith(color: Palette.inkDim),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.matchingSub,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: AppText.statusLabel,
                ),
              ],
            ),
          ),
          _Clock(
            gameState: _gameState,
            side: _side,
            phase: _phase,
            metrics: _metrics,
          ),
        ],
      );
    }

    final isWaitingTurn = _phase == .live && !active;

    return TurnSurface(
      key: E2eKeys.gameTurnStrip(player.nickname),
      isLit: active,
      bleed: _turnBleed,
      child: Row(
        key: E2eKeys.gameSeat(player.nickname),
        spacing: 6,
        children: [
          TurnRing(
            isLit: active,
            child: game.recordable
                // A live camera is not dimmed: the ring says enough, and a
                // video under a fade is a picture of a fault.
                ? RecordingMiniTile(
                    gameId: _gameId,
                    nickname: player.nickname,
                    isSpectator: _gameState.isSpectator,
                    isConnectable: canJoinRecordingRoom(_gameState.status),
                    hidden: _hidden,
                    size: tileSize,
                    badgeSize: _metrics.badgeSize,
                    isOwn: isOwn,
                    opponentNickname: isOwn
                        ? (_side == .white
                                  ? game.blackPlayer
                                  : game.whitePlayer)
                              ?.nickname
                        : null,
                  )
                : TurnDim(
                    isDimmed: isWaitingTurn,
                    child: TileAvatar(
                      name: player.nickname,
                      imageUrl: player.avatarUrl,
                      size: tileSize,
                    ),
                  ),
          ),
          Expanded(
            child: TurnDim(
              isDimmed: isWaitingTurn,
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .start,
                children: [
                  Row(
                    spacing: 5,
                    children: [
                      // Half a small phone's bar has no room for it beside
                      // the name: the captures under the plates carry the
                      // colours.
                      if (!isCramped) _SideSwatch(side: _side),
                      Flexible(
                        child: GestureDetector(
                          onTap: () =>
                              openUserProfile(context, player.nickname),
                          behavior: .opaque,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: Text(
                              player.nickname,
                              maxLines: 1,
                              overflow: .ellipsis,
                              style: AppText.captionStrong,
                            ),
                          ),
                        ),
                      ),
                      // The computer is always marked as the computer
                      // (EG-883).
                      if (_gameState.isBotAt(_side)) const BotBadge(),
                      // The Kickstarter backer badge (EG-877), as on the
                      // profile and the lobby row.
                      if (player.backerBadgeLabel case final backer?) ...[
                        const SizedBox(width: 6),
                        BackerBadge(
                          label: backer,
                          icon: player.backerBadgeIcon,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  // Scales down rather than overflowing: a rating chip beside
                  // a status word does not fit half a 390px bar at its
                  // natural size, and the seat status is the longer half. The
                  // wide bar already does this with its own tag.
                  FittedBox(
                    fit: .scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      mainAxisSize: .min,
                      spacing: 6,
                      children: [
                        _RatingChip(rating: player.rating),
                        if (won)
                          const _WinnerTag()
                        else if (_phase == .waiting)
                          _SeatStatusTag(
                            gameId: _gameId,
                            gameState: _gameState,
                            side: _side,
                          ),
                        // Whose move it is, said where the player is looking
                        // rather than in a pill under the board (EG-809).
                        if (active)
                          TurnTag(
                            label: _turnLabel(context, _gameState, _side),
                          ),
                        if (_hasCaptures)
                          _CapturedRow(
                            gameState: _gameState,
                            side: _side,
                            right: false,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_hasScoreChip)
            TurnDim(
              isDimmed: isWaitingTurn,
              child: _ScoreChip(
                gameId: _gameId,
                gameState: _gameState,
                isFinished: _phase == .finished,
              ),
            ),
          _Clock(
            gameState: _gameState,
            side: _side,
            phase: _phase,
            metrics: _metrics,
          ),
        ],
      ),
    );
  }
}

/// What the strip of the player to move says: "Your move" to that player,
/// "Thinking…" to the one waiting on them, and "to move" to a spectator.
String _turnLabel(BuildContext context, GameState gameState, GameSide side) {
  final l10n = context.t.game.infoBar;

  if (gameState.isSpectator) return l10n.toMove;

  return side == gameState.ownSide ? l10n.yourMove : l10n.thinking;
}

/// One player's strip, for a layout that seats them around the board instead of
/// stacking them inside the bar.
///
/// The phone's info bar keeps only its top row, so everything a player needs to
/// know about the other one — clock, rating, camera, captured material, whose
/// move it is — travels down here with them. Deliberately the same widget the
/// compact bar uses: two implementations of a player plate is how they drift.
class BoardPlayerStrip extends ConsumerWidget {
  /// The gold of the player to move reaches over the strip's own padding and
  /// most of the card's around it, short of the card's edge.
  static const _stripBleed = EdgeInsets.symmetric(horizontal: 6, vertical: 6);

  const BoardPlayerStrip({
    super.key,
    required this._gameId,
    required this._side,
    this._hasScoreChip = false,
  });

  final String _gameId;
  final GameSide _side;

  /// Whether the series score rides on this strip — the one across the board,
  /// as the mockup's split layout has it.
  final bool _hasScoreChip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The round the board shows: after the game that is the one under the
    // analysis cursor, whose seats a rematch may have swapped (EG-569).
    final gameState = ref.watch(boardGameStateProvider(_gameId));

    if (gameState?.lobbyGame == null) return const SizedBox.shrink();

    final isHidden = ref.watch(videoHiddenProvider(_gameId));
    final windowWidth = MediaQuery.sizeOf(context).width;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: LayoutBuilder(
        builder: (context, constraints) => _CompactPlayer(
          gameId: _gameId,
          gameState: gameState!,
          phase: _phaseOf(gameState),
          side: _side,
          hidden: isHidden,
          metrics: SeatMetrics.forStrip(
            windowWidth: windowWidth,
            stripWidth: constraints.maxWidth,
          ),
          hasCaptures: true,
          hasScoreChip: _hasScoreChip,
          turnBleed: _stripBleed,
        ),
      ),
    );
  }
}

/// The waiting-opponent camera slot in the compact players row.
class _CompactWaitingTile extends StatelessWidget {
  const _CompactWaitingTile({required this._size});

  final double _size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Palette.navy1,
        border: Border.all(color: Palette.lineStrong),
        borderRadius: BorderRadius.circular(9),
      ),
      child: const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2, color: Palette.yellow),
      ),
    );
  }
}

/// Turns the board around from the compact bar — the one place on these tiers
/// that is on screen in every phase and for everyone, player or spectator
/// (EG-568). Icon only: the row already carries the game's meta and the
/// recording chip, and a 390px phone has no width for another word.
class _FlipButton extends StatelessWidget {
  const _FlipButton({required this._onTap});

  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final label = context.t.game.infoBar.flipBoard;

    return Tooltip(
      message: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadii.brSm,
        child: InkWell(
          key: E2eKeys.gameFlipBoard,
          onTap: _onTap,
          borderRadius: AppRadii.brSm,
          child: Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: Palette.line),
              borderRadius: AppRadii.brSm,
            ),
            child: const Icon(Icons.cached, size: 14, color: Palette.inkDim),
          ),
        ),
      ),
    );
  }
}

/// `.mgh-eye` — toggles local feed visibility in the compact bar. Recording and
/// publishing keep running; this only hides the tiles on the local screen.
///
/// Without [_hasLabel] it is the eye alone, whose glyph and colour still say
/// which way it goes, and the word it dropped is its tooltip.
class _HideButton extends StatelessWidget {
  const _HideButton({
    required this._isHidden,
    required this._hasLabel,
    required this._onTap,
  });

  final bool _isHidden;
  final bool _hasLabel;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;
    final color = _isHidden ? Palette.yellow : Palette.inkDim;
    final label = _isHidden ? l10n.show : l10n.hide;

    final button = Material(
      color: Colors.transparent,
      borderRadius: AppRadii.brSm,
      child: InkWell(
        key: E2eKeys.gameHideVideo,
        onTap: _onTap,
        borderRadius: AppRadii.brSm,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: _hasLabel ? 9 : 6,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: Palette.line),
            borderRadius: AppRadii.brSm,
          ),
          child: Row(
            mainAxisSize: .min,
            spacing: 5,
            children: [
              Icon(
                _isHidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 14,
                color: color,
              ),
              if (_hasLabel)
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
      ),
    );

    if (_hasLabel) return button;

    return Tooltip(message: label, child: button);
  }
}

/// A player's Spectators can see me in the compact bar, after Hide: icon only,
/// like the flip, since the row has no width for the words. Gold while
/// spectators see the player, dim while only the opponent and the recording
/// do; the tooltip says which.
class _SpectatorsButton extends StatelessWidget {
  const _SpectatorsButton({required this._isVisible, required this._onTap});

  final bool _isVisible;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;

    return Tooltip(
      message: _isVisible ? l10n.spectatorsOnHint : l10n.spectatorsOffHint,
      child: Semantics(
        label: l10n.spectatorsCanSee,
        toggled: _isVisible,
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadii.brSm,
          child: InkWell(
            key: E2eKeys.gameSpectatorAccess,
            onTap: _onTap,
            borderRadius: AppRadii.brSm,
            child: Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: Palette.line),
                borderRadius: AppRadii.brSm,
              ),
              child: Icon(
                _isVisible ? Icons.groups_outlined : Icons.group_off_outlined,
                size: 14,
                color: _isVisible ? Palette.yellow : Palette.inkDim,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bare round-score chip used in the compact captures row — no rated/casual
/// icon, just the score.
class _ScoreChip extends StatelessWidget {
  const _ScoreChip({
    required this.gameId,
    required this.gameState,
    required this.isFinished,
  });

  final String gameId;
  final GameState gameState;
  final bool isFinished;

  @override
  Widget build(BuildContext context) {
    return HeadToHeadAnchor(
      key: E2eKeys.gameH2h,
      gameId: gameId,
      gameState: gameState,
      isFinished: isFinished,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          border: Border.all(color: Palette.lineStrong),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          gameState.seriesScore,
          style: AppText.label.copyWith(
            fontSize: 11.5,
            letterSpacing: 0,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Zone 1 — game meta
// ---------------------------------------------------------------------------

class _MetaZone extends ConsumerWidget {
  const _MetaZone({required this._gameState, required this._phase});

  final GameState _gameState;
  final _Phase _phase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.infoBar;
    final game = _gameState.lobbyGame!;

    final timeText = game.timeLimit == .limited
        ? l10n.timeControl(
            minutes: formatDurationInFractionalMins(game.time),
            seconds: game.timeIncrement.inSeconds,
          )
        : l10n.noLimit;

    final ratingText = game.rating == .rated ? l10n.rated : l10n.casual;
    final statusText = _statusText(context, ref, _gameState, _phase);

    return Row(
      mainAxisSize: .min,
      spacing: 9,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Palette.navyPanel,
            borderRadius: BorderRadius.circular(8),
          ),
          child: GameVariantIcon(
            variant: game.variant,
            size: 18,
            color: Palette.yellow,
          ),
        ),
        Column(
          mainAxisSize: .min,
          crossAxisAlignment: .start,
          children: [
            Text(
              '${game.variant.label(context)} · $timeText',
              maxLines: 1,
              style: AppText.captionStrong,
            ),
            Text(
              '$ratingText · $statusText',
              maxLines: 1,
              style: AppText.statusLabel.copyWith(color: Palette.inkDim),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Zone 2 — players, clocks and controls
// ---------------------------------------------------------------------------

class _PlayersZone extends StatelessWidget {
  const _PlayersZone({
    required this._gameId,
    required this._gameState,
    required this._phase,
  });

  final String _gameId;
  final GameState _gameState;
  final _Phase _phase;

  @override
  Widget build(BuildContext context) {
    final game = _gameState.lobbyGame!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Palette.navyPanel,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(11),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            _Clock(gameState: _gameState, side: .white, phase: _phase),
            Expanded(
              child: _PlayerSide(
                gameId: _gameId,
                player: game.whitePlayer,
                side: .white,
                gameState: _gameState,
                phase: _phase,
              ),
            ),
            _CenterBadge(
              gameId: _gameId,
              gameState: _gameState,
              isFinished: _phase == .finished,
            ),
            Expanded(
              child: _PlayerSide(
                gameId: _gameId,
                player: game.blackPlayer,
                side: .black,
                gameState: _gameState,
                phase: _phase,
                right: true,
              ),
            ),
            if (!_gameState.isSpectator)
              _Controls(gameId: _gameId, gameState: _gameState, phase: _phase),
            _Clock(gameState: _gameState, side: .black, phase: _phase),
          ],
        ),
      ),
    );
  }
}

class _Clock extends HookWidget {
  const _Clock({
    required this._gameState,
    required this._side,
    required this._phase,
    this._metrics,
  });

  final GameState _gameState;
  final GameSide _side;
  final _Phase _phase;

  /// The inline clock of the compact tiers (no side tag), sized for the tier;
  /// null for the wide bar's plate.
  final SeatMetrics? _metrics;

  /// How long a beat of the last seconds takes to dim or to come back.
  static const _clockBeat = Duration(milliseconds: 220);

  static String _fmt(Duration d) {
    final h = d.inHours;
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');

    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.infoBar;
    final limited = _gameState.lobbyGame!.timeLimit == .limited;
    final active = _phase == .live && _gameState.currentSide == _side;
    final won = _phase == .finished && _gameState.winnerSide == _side;
    final drawn = _gameState.status == .drawn;

    // The server charges nobody until both sides have moved (the first two
    // plies are free, and no deadline is armed while the game is still
    // `started`), so a clock that counted before that showed time the player
    // was not losing and then jumped back up on black's first move. Mirror the
    // server: highlight the side to move, but tick only once both have moved.
    final isRunning = active && _gameState.history.length >= 2;

    final baseTime = _side == .white
        ? _gameState.whitePlayerTime
        : _gameState.blackPlayerTime;

    final since = _gameState.timersUpdatedAt ?? _gameState.receivedAt;

    final remaining = useState(baseTime);

    useEffect(() {
      remaining.value = baseTime;

      return null;
    }, [baseTime, isRunning]);

    useInterval(
      () {
        final left = baseTime - DateTime.now().difference(since);

        remaining.value = left.isNegative ? Duration.zero : left;
      },
      isRunning && limited && remaining.value > Duration.zero
          ? const Duration(milliseconds: 500)
          : Duration.zero,
    );

    final low =
        _phase == .live &&
        limited &&
        remaining.value < const Duration(seconds: 60);

    // The last ten seconds of whichever clock is running beat (EG-733). The
    // plate keeps its size and colour; only the figures dim and come back, so
    // nothing around it moves.
    final timeOpacity = isRunning && limited && isLowTimeBeat(remaining.value)
        ? 0.4
        : 1.0;

    final timeText = switch (_phase) {
      .finished => won ? '1' : (drawn ? '½' : '0'),
      _ => limited ? _fmt(remaining.value) : '∞',
    };

    final timeColor = won
        ? Palette.yellow
        : low
        ? Palette.red
        : _phase == .finished
        ? Palette.inkDim
        : active
        ? Palette.yellow
        : Palette.ink;

    // While the game is live the plate says whose move it is: filled gold for
    // the side to move, red instead once its time runs low, outlined grey for
    // the side that waits (EG-809). Outside play it keeps its old face.
    final face = _phase == .live
        ? ClockFace.of(isToMove: active, isLow: low)
        : null;

    final game = _gameState.lobbyGame!;

    final nickname =
        (_side == .white ? game.whitePlayer : game.blackPlayer)?.nickname;

    final key = nickname == null ? null : E2eKeys.gameTurnClock(nickname);
    final duration = turnSwitchDurationOf(context);
    final ambient = DefaultTextStyle.of(context).style;

    if (_metrics case final metrics?) {
      return AnimatedContainer(
        key: key,
        duration: duration,
        curve: Curves.easeOut,
        padding: metrics.clockPadding,
        decoration: BoxDecoration(
          color: face?.fill(Palette.navy1) ?? Palette.navy1,
          border: Border.all(
            color: face?.border ?? (won ? Palette.yellow : Palette.line),
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: AnimatedOpacity(
          opacity: timeOpacity,
          duration: _clockBeat,
          child: AnimatedDefaultTextStyle(
            duration: duration,
            curve: Curves.easeOut,
            // Merged over the ambient style, as a `Text`'s own style is:
            // the family comes from the theme.
            style: ambient.merge(
              AppText.bodyStrong.copyWith(
                fontSize: metrics.clockFontSize,
                fontWeight: FontWeight.w900,
                height: 1,
                letterSpacing: -0.4,
                color: face?.digits ?? timeColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            child: Text(timeText),
          ),
        ),
      );
    }

    final idleFill = _side == .white
        ? Palette.whiteSideOverlay
        : Palette.blackSideOverlay;

    return AnimatedContainer(
      key: key,
      duration: duration,
      curve: Curves.easeOut,
      // Finished plates show only the single-digit result, so they don't need
      // the live clock's width floor — keeping it would squeeze the player
      // plates past their avatar's minimum and overflow near the desktop/tablet
      // boundary (where the Rematch button also joins the row).
      constraints: BoxConstraints(minWidth: _phase == .finished ? 56 : 104),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
      decoration: BoxDecoration(
        color: face?.fill(idleFill) ?? (won ? Palette.yellowFill20 : idleFill),
        border: Border.all(
          color: face?.border ?? (won ? Palette.yellow : Palette.line),
        ),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        mainAxisAlignment: .center,
        children: [
          AnimatedOpacity(
            opacity: timeOpacity,
            duration: _clockBeat,
            child: AnimatedDefaultTextStyle(
              duration: duration,
              curve: Curves.easeOut,
              style: ambient.merge(
                AppText.bodyStrong.copyWith(
                  fontSize: _phase == .finished && !won ? 22 : 27,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  height: 1,
                  color: face?.digits ?? timeColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              child: Text(timeText),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            (_side == .white ? l10n.white : l10n.black).toUpperCase(),
            style: AppText.label.copyWith(
              fontSize: 10,
              letterSpacing: 1.4,
              color: switch (face) {
                .lit || .urgent => Palette.navy1,
                _ => Palette.inkFaint,
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerSide extends StatelessWidget {
  const _PlayerSide({
    required this._gameId,
    required this._player,
    required this._side,
    required this._gameState,
    required this._phase,
    this._right = false,
  });

  final String _gameId;
  final User? _player;
  final GameSide _side;
  final GameState _gameState;
  final _Phase _phase;
  final bool _right;

  @override
  Widget build(BuildContext context) {
    if (_player == null) {
      return _WaitingCard(right: _right);
    }

    final active = _phase == .live && _gameState.currentSide == _side;
    final won = _phase == .finished && _gameState.winnerSide == _side;
    final direction = _right ? TextDirection.rtl : TextDirection.ltr;
    const padding = EdgeInsets.fromLTRB(6, 5, 8, 5);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: _side == .white
            ? Palette.whiteSideOverlay
            : Palette.blackSideOverlay,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active ? Palette.lineStrong : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: TurnSurface(
        key: E2eKeys.gameTurnStrip(_player.nickname),
        isLit: active,
        // Over the plate's own padding, to its border.
        bleed: padding,
        edgeDirection: direction,
        radius: 8.5,
        child: TurnDim(
          isDimmed: _phase == .live && !active,
          child: Row(
            textDirection: direction,
            spacing: 9,
            children: [
              TurnRing(
                isLit: active,
                radius: 10,
                // The wide bar sits beside the desktop video panel, which
                // carries the feeds; the compact tiers' camera tiles are
                // [_CompactPlayer]'s.
                child: TileAvatar(
                  name: _player.nickname,
                  imageUrl: _player.avatarUrl,
                  size: 38,
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: _right ? .end : .start,
                  children: [
                    // Scale the identity line and the status tag down rather
                    // than overflow when the plate is squeezed (narrow
                    // windows or the global zoom shrinking the logical
                    // width).
                    FittedBox(
                      fit: .scaleDown,
                      alignment: _right
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Row(
                        textDirection: direction,
                        mainAxisSize: .min,
                        spacing: 6,
                        children: [
                          _SideSwatch(side: _side),
                          GestureDetector(
                            onTap: () =>
                                openUserProfile(context, _player.nickname),
                            behavior: .opaque,
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: Text(
                                _player.nickname,
                                maxLines: 1,
                                style: AppText.captionStrong,
                              ),
                            ),
                          ),
                          // The computer is always marked as the
                          // computer (EG-883).
                          if (_gameState.isBotAt(_side)) const BotBadge(),
                          _RatingChip(rating: _player.rating),
                          if (_player.backerBadgeLabel case final backer?)
                            BackerBadge(
                              label: backer,
                              icon: _player.backerBadgeIcon,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: .scaleDown,
                      alignment: _right
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: _phase == .waiting
                          ? _SeatStatusTag(
                              gameId: _gameId,
                              gameState: _gameState,
                              side: _side,
                            )
                          : won
                          ? const _WinnerTag()
                          : active
                          ? TurnTag(
                              label: _turnLabel(context, _gameState, _side),
                            )
                          : _CapturedRow(
                              gameState: _gameState,
                              side: _side,
                              right: _right,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideSwatch extends StatelessWidget {
  const _SideSwatch({required this._side});

  final GameSide _side;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: _side == .white ? Palette.ink : Palette.navy2,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(
          color: _side == .white ? Palette.navy1 : Palette.inkFaint,
        ),
      ),
    );
  }
}

/// A player's rating, or a dash when the server did not send one.
///
/// Never a stand-in number: the plaque used to fall back to 1500, which reads
/// as a real rating and is a different claim from "not rated yet".
class _RatingChip extends StatelessWidget {
  const _RatingChip({required this._rating});

  final int? _rating;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Palette.yellowFill12,
        border: Border.all(color: Palette.lineStrong),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        _rating?.toString() ?? '—',
        style: AppText.pill.copyWith(fontSize: 10.5, height: 16 / 10.5),
      ),
    );
  }
}

class _WinnerTag extends StatelessWidget {
  const _WinnerTag();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 4,
      children: [
        const Icon(Icons.emoji_events, size: 13, color: Palette.yellow),
        Text(
          context.t.game.infoBar.winner.toUpperCase(),
          style: AppText.label.copyWith(
            fontSize: 9.5,
            letterSpacing: 1.0,
            color: Palette.yellow,
          ),
        ),
      ],
    );
  }
}

/// Whether the player at this seat holds the capture a Full table records.
///
/// Was a constant green ✓ READY pinned to White, so a creator who took Black
/// got it drawn on the empty seat opposite them — and it said "ready" whatever
/// the camera was doing, which before the game starts is the one thing worth
/// knowing. Only the viewer's own seat can answer: the opponent has not joined
/// the room yet, so nothing here knows anything about their devices.
///
/// It reads the grant the click that created the table holds for it; nothing
/// is opened to find out. An Off seat records nothing and carries no tag.
/// Drawn only while the table waits: once the game starts its room takes the
/// grant, which is then forgotten here, and must not read as not shared.
class _SeatStatusTag extends ConsumerWidget {
  const _SeatStatusTag({
    required this._gameId,
    required this._gameState,
    required this._side,
  });

  final String _gameId;
  final GameState _gameState;
  final GameSide _side;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRecordable = _gameState.lobbyGame?.recordable == true;

    if (_gameState.isSpectator ||
        _side != _gameState.ownSide ||
        !isRecordable) {
      return const SizedBox.shrink();
    }

    final l10n = context.t.game.infoBar;
    final isHeld = ref.watch(
      captureGrantProvider.select(
        (grant) => grant?.isHeldFor(_gameId) ?? false,
      ),
    );

    final (label, color, icon) = isHeld
        ? (l10n.ready, Palette.green, Icons.check)
        : (l10n.notShared, Palette.red, Icons.error_outline);

    return Row(
      mainAxisSize: .min,
      spacing: 4,
      children: [
        Icon(icon, size: 13, color: color),
        Text(
          label.toUpperCase(),
          style: AppText.label.copyWith(fontSize: 9.5, color: color),
        ),
      ],
    );
  }
}

class _CapturedRow extends StatelessWidget {
  const _CapturedRow({
    required this._gameState,
    required this._side,
    required this._right,
  });

  static const Map<GameSide, List<Piece>> _capturablePieces = {
    .black: [
      .whitePawn,
      .whiteRook,
      .whiteKnight,
      .whiteBishop,
      .whiteQueen,
      .whiteKing,
    ],
    .white: [
      .blackPawn,
      .blackRook,
      .blackKnight,
      .blackBishop,
      .blackQueen,
      .blackKing,
    ],
  };

  final GameState _gameState;
  final GameSide _side;
  final bool _right;

  int _countCapturedPiecesOfType(Piece piece) {
    final pieceCount = _gameState.capturedPieces.get(piece) ?? 0;

    final oppositePieceCount =
        _gameState.capturedPieces.get(piece.opposite) ?? 0;

    return pieceCount < oppositePieceCount
        ? 0
        : pieceCount - oppositePieceCount;
  }

  @override
  Widget build(BuildContext context) {
    // A crazyhouse capture goes into the capturer's hand, shown beside the
    // board; a count of what is off the board means nothing when pieces come
    // back. The row keeps its height, so nothing around it moves.
    if (_gameState.lobbyGame?.variant == .crazyHouse) {
      return const SizedBox(height: 16);
    }

    final children = _capturablePieces[_side]!
        .map((piece) {
          final piecesOfType = _countCapturedPiecesOfType(piece);

          return List.filled(
            piecesOfType,
            piece == .blackPawn || piece == .whitePawn
                ? SizedBox(
                    width: 6,
                    height: 16,
                    child: OverflowBox(
                      maxWidth: 16,
                      child: PieceIcon(piece: piece),
                    ),
                  )
                : PieceIcon(piece: piece),
          );
        })
        .flattened
        .toList();

    // `.mc-adv` — the lead in points, beside the captures of the side that
    // has it.
    final advantage = _gameState.materialAdvantage;

    return SizedBox(
      height: 16,
      child: Row(
        mainAxisSize: .min,
        textDirection: _right ? TextDirection.rtl : TextDirection.ltr,
        children: [
          ...children,
          if (advantage != null && advantage.side == _side)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 2),
              child: Text(
                '+${advantage.points}',
                style: AppText.label.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                  color: Palette.green,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WaitingCard extends StatelessWidget {
  const _WaitingCard({this._right = false});

  final bool _right;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.infoBar;

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 5, 8, 5),
      decoration: BoxDecoration(
        color: Palette.blackSideOverlay,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        textDirection: _right ? TextDirection.rtl : TextDirection.ltr,
        spacing: 9,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.navyPanel,
              border: Border.all(color: Palette.lineStrong),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Palette.yellow,
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: _right ? .end : .start,
              children: [
                Text(
                  l10n.waitingForOpponent,
                  textAlign: _right ? .right : .left,
                  style: AppText.captionStrong,
                  overflow: .ellipsis,
                ),
                Text(
                  l10n.matchingSub,
                  textAlign: _right ? .right : .left,
                  style: AppText.statusLabel,
                  overflow: .ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterBadge extends StatelessWidget {
  const _CenterBadge({
    required this.gameId,
    required this.gameState,
    required this.isFinished,
  });

  final String gameId;
  final GameState gameState;
  final bool isFinished;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: .center,
      mainAxisSize: .min,
      spacing: 6,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Palette.whiteSideOverlay,
            border: Border.all(color: Palette.lineStrong),
            borderRadius: BorderRadius.circular(8),
          ),
          child: GameRatingIcon(
            rating: gameState.lobbyGame!.rating,
            size: 17,
            color: Palette.yellow,
          ),
        ),
        HeadToHeadAnchor(
          gameId: gameId,
          gameState: gameState,
          isFinished: isFinished,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              border: Border.all(color: Palette.lineStrong),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              gameState.seriesScore,
              style: AppText.label.copyWith(
                fontSize: 11.5,
                letterSpacing: 0,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Player controls — resign / cancel / rematch + the actions menu
// ---------------------------------------------------------------------------

/// Closes an open table and leaves.
///
/// Its own widget because the compact bar needs it too: `_Controls` only ever
/// reaches the wide bar, so on a phone an open table had no exit but the
/// browser's back button — with the stake already in escrow.
class _CancelTableButton extends ConsumerWidget {
  const _CancelTableButton({required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch (not read) the notifier so the auto-dispose provider stays alive
    // for this widget's lifetime — otherwise the captured controller's Ref is
    // disposed before the tap runs.
    final controller = ref.watch(gameControllerProvider(_gameId).notifier);

    return _DangerButton(
      icon: Icons.close,
      label: context.t.game.infoBar.cancel,
      onPressed: () async {
        await controller.cancelWaitingGame();

        if (context.mounted) {
          context.go('/');
        }
      },
    );
  }
}

class _Controls extends HookConsumerWidget {
  const _Controls({
    required this._gameId,
    required this.gameState,
    required this._phase,
  });

  final String _gameId;
  final GameState gameState;
  final _Phase _phase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch (not read) the notifier so the auto-dispose provider stays alive
    // for this widget's lifetime — otherwise the captured controller's Ref is
    // disposed before a delayed button tap (e.g. Cancel) runs.
    return IntrinsicWidth(
      child: Column(
        mainAxisAlignment: .center,
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        spacing: 5,
        children: [
          switch (_phase) {
            .finished => RematchControl(gameId: _gameId, gameState: gameState),
            .waiting when gameState.isClosedTable => const SizedBox.shrink(),
            .waiting => _CancelTableButton(gameId: _gameId),
            // The one set of controls a game has (EG-731): the phase button,
            // the "…" menu and their confirmations, as the phone tiers show
            // them beside the move bar. The bar used to carry a second,
            // simpler set of its own — a move-back sent with no question, no
            // fifteen seconds — beside the row of icons under the move list.
            .live => GameControls(gameId: _gameId, style: .bar),
          },
        ],
      ),
    );
  }
}

class _DangerButton extends StatelessWidget {
  const _DangerButton({
    required this._icon,
    required this._label,
    required this._onPressed,
  });

  final IconData _icon;
  final String _label;
  final VoidCallback _onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: Palette.red,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        minimumSize: const Size.fromHeight(32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        side: const BorderSide(color: Palette.redFill16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: AppText.label.copyWith(fontSize: 11.5, letterSpacing: 0),
      ),
      icon: Icon(_icon, size: 13, color: Palette.red),
      label: Text(_label),
      onPressed: _onPressed,
    );
  }
}

// ---------------------------------------------------------------------------
// Zone 3 — audience stats
// ---------------------------------------------------------------------------

/// The pot less the house cut — what a decisive result is worth to the winner.
Money _winnerTakes(Money stake, int? rakeBps) {
  final pot = stake + stake;

  if (rakeBps == null || rakeBps <= 0) return pot;

  // Basis points: 500 is 5% of one stake, which is what the server takes off
  // the winner's credit.
  return pot - stake.multiplyByFixed(Fixed.fromNum(rakeBps / 10000));
}

class _StatsZone extends ConsumerWidget {
  const _StatsZone({
    required this._gameId,
    required this._gameState,
    this._isRoomy = true,
  });

  final String _gameId;
  final GameState _gameState;

  /// Whether there is room beside the plaques for the whole strip.
  final bool _isRoomy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.infoBar;
    final stake = _gameState.lobbyGame?.bet;
    final hasStake = stake != null && !stake.isZero;

    final spectatorCount =
        ref.watch(spectatorsFeedProvider(_gameId)).value?.viewers ?? 0;

    return Row(
      mainAxisSize: .min,
      spacing: 26,
      children: [
        // Twice the per-player stake. Not `stakeAmount`: the server writes that
        // column at settlement, so it is null for the whole game the tile is
        // supposed to describe.
        if (hasStake && _isRoomy)
          Tooltip(
            message: l10n.stakeEach(amount: formatMoneyNoTrailingZeroes(stake)),
            child: _Stat(
              // What the winner actually takes, not the gross pot. The same
              // game used to quote three different numbers at three moments:
              // the offer promised the stake doubled less the rake, the result
              // screen showed the settled rake, and this tile — the one on
              // screen while a player decides whether to keep playing — showed
              // neither. Falls back to the pot when the frame carries no rate.
              value: formatMoneyNoTrailingZeroes(
                _winnerTakes(stake, _gameState.settlementRakeBps),
              ),
              label: l10n.prizePool,
              leading: const Coin(size: 15, color: Palette.yellow),
            ),
          ),
        _Stat(
          value: spectatorCount.toString(),
          label: l10n.spectators,
          leading: const Icon(Icons.group, size: 15, color: Palette.yellow),
        ),
        if (_isRoomy) _FollowersStat(gameState: _gameState),
      ],
    );
  }
}

/// How many people follow the two players, added together.
///
/// A fact about the board rather than about whoever is watching it, like the
/// spectator count and the pot beside it. An empty seat adds nothing, so a
/// waiting room shows the seated player's own following — and until both counts
/// have arrived the tile shows a dash rather than a total that is about to
/// change.
class _FollowersStat extends ConsumerWidget {
  const _FollowersStat({required this._gameState});

  final GameState _gameState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.infoBar;

    return _Stat(
      value: _followersTotal(ref, _gameState),
      label: l10n.followers,
      leading: const Icon(
        Icons.person_outline,
        size: 15,
        color: Palette.yellow,
      ),
    );
  }
}

/// Both players' followers added together, or a dash until both counts are
/// in — see [_FollowersStat].
String _followersTotal(WidgetRef ref, GameState gameState) {
  final game = gameState.lobbyGame;

  final counts = [game?.whitePlayer?.id, game?.blackPlayer?.id].nonNulls
      .map((id) => ref.watch(followCountsProvider(id)).value?.followers)
      .toList();

  final isKnown = counts.isNotEmpty && counts.every((count) => count != null);

  final total = counts.nonNulls.fold(0, (sum, count) => sum + count);

  return isKnown ? total.toString() : '—';
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this._value,
    required this._label,
    required this._leading,
  });

  final String _value;
  final String _label;
  final Widget _leading;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      spacing: 3,
      children: [
        Row(
          mainAxisSize: .min,
          spacing: 6,
          children: [
            _leading,
            Text(
              _value,
              style: AppText.bodyStrong.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        Text(
          _label,
          style: AppText.statusLabel.copyWith(color: Palette.inkDim),
        ),
      ],
    );
  }
}

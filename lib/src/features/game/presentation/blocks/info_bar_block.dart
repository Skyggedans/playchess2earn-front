import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/router.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/game/application/game_connection.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/video_block.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/game_enum_extensions.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/game_state_extensions.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/head_to_head_anchor.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_rating_icon.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_variant_icon.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/piece_icon.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/rematch_stake_gate.dart';
import 'package:playchess2earn/src/features/recording/integration/media_adapter.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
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
    // Below the wide rung the bar restacks into the mockup's three-row
    // MGameHeader (meta + rec / players with inline tiles & clocks / captures).
    // It follows the page tier — same rung, same window — because the single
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
                      isCompact: false,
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
// Compact bar — the mockup's three-row MGameHeader
// ---------------------------------------------------------------------------

/// The info bar restacked for compact tiers: a meta + recording row, a players
/// row with inline camera tiles and clocks, then a captures + score row.
class _CompactBar extends HookWidget {
  const _CompactBar({
    required this._gameId,
    required this._gameState,
    required this._phase,
  });

  final String _gameId;
  final GameState _gameState;
  final _Phase _phase;

  @override
  Widget build(BuildContext context) {
    // Local feed visibility — hiding stops the tiles rendering on this screen
    // while recording and publishing keep running.
    final isHidden = useState(false);

    return LayoutBuilder(
      builder: (context, constraints) {
        // A small phone gets the mockup's tighter header: smaller camera
        // tiles, less padding, a name that gives way before the clock does.
        final isTight = constraints.isNarrowerThan(Breakpoints.smallPhone);

        return _CompactRows(
          gameId: _gameId,
          gameState: _gameState,
          phase: _phase,
          isHidden: isHidden.value,
          isTight: isTight,
          onToggleHidden: () => isHidden.value = !isHidden.value,
        );
      },
    );
  }
}

/// The three rows themselves, once the bar knows how much room it has.
class _CompactRows extends StatelessWidget {
  const _CompactRows({
    required this._gameId,
    required this._gameState,
    required this._phase,
    required this._isHidden,
    required this._isTight,
    required this._onToggleHidden,
  });

  final String _gameId;
  final GameState _gameState;
  final _Phase _phase;
  final bool _isHidden;
  final bool _isTight;
  final VoidCallback _onToggleHidden;

  @override
  Widget build(BuildContext context) {
    final game = _gameState.lobbyGame!;
    final isWaiting = _phase == .waiting;
    // On a phone the players hug the board (see [BoardPlayerStrip]), so the bar
    // keeps only its top row — the mockup's MTopBar. Rendering them here as well
    // would draw both players twice. Read from the window, exactly as the bar's
    // own tier decision is, so the two cannot disagree.
    final hasPlayerRows = MediaQuery.sizeOf(context).width > Breakpoints.phone;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        // Row 1 — game meta + recording status.
        Padding(
          padding: const EdgeInsets.fromLTRB(11, 8, 11, 8),
          child: Row(
            spacing: 9,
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
              if (game.recordable)
                Expanded(
                  child: RecModeChip(recording: isBeingRecorded(_gameState)),
                ),
              if (game.recordable && !isWaiting)
                _HideButton(hidden: _isHidden, onTap: _onToggleHidden),
            ],
          ),
        ),
        if (hasPlayerRows) ...[
          const Divider(height: 1, color: Palette.line),
          // Row 2 — players with inline camera tiles and clocks.
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: _isTight ? 4 : 6,
              vertical: _isTight ? 7 : 8,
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
                      side: .white,
                      hidden: _isHidden,
                      isTight: _isTight,
                    ),
                  ),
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
                      side: .black,
                      hidden: _isHidden,
                      isTight: _isTight,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (isWaiting && !_gameState.isSpectator) ...[
          const Divider(height: 1, color: Palette.line),
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 8, 11, 9),
            child: _CancelTableButton(gameId: _gameId),
          ),
        ],
        if (!isWaiting && hasPlayerRows) ...[
          const Divider(height: 1, color: Palette.line),
          // Row 3 — captured material + score.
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
                        side: .white,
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
                        side: .black,
                        right: true,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        // The audience stats, which the compact bar simply did not have. Last,
        // so the board keeps the top of the screen.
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
    required this._isTight,
    this._isBoardStrip = false,
  });

  /// Camera tile edge: the mockup's 44px, dropping to 32 on a small phone.
  static const double _tileSize = 44;
  static const double _tightTileSize = 32;

  final String _gameId;
  final GameState _gameState;
  final _Phase _phase;
  final GameSide _side;
  final bool _hidden;
  final bool _isTight;

  /// Hugging the board rather than sitting in the bar, which is where the phone
  /// puts it: the captured material and "· to move" come along, because the bar
  /// rows that used to carry them are not on screen.
  final bool _isBoardStrip;

  @override
  Widget build(BuildContext context) {
    final game = _gameState.lobbyGame!;
    final player = _side == .white ? game.whitePlayer : game.blackPlayer;
    final active = _phase == .live && _gameState.currentSide == _side;
    final won = _phase == .finished && _gameState.winnerSide == _side;
    final tileSize = _isTight ? _tightTileSize : _tileSize;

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
            compact: true,
          ),
        ],
      );
    }

    return Row(
      spacing: 6,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            boxShadow: active
                ? const [
                    BoxShadow(color: Palette.yellowGlow, spreadRadius: 1.5),
                  ]
                : null,
          ),
          child: game.recordable
              ? RecordingMiniTile(
                  gameId: _gameId,
                  nickname: player.nickname,
                  isSpectator: _gameState.isSpectator,
                  isConnectable: canJoinRecordingRoom(_gameState.status),
                  hidden: _hidden,
                  size: tileSize,
                )
              : TileAvatar(
                  name: player.nickname,
                  imageUrl: player.avatarUrl,
                  size: tileSize,
                ),
        ),
        Expanded(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Row(
                spacing: 5,
                children: [
                  if (active) const PulsingDot(color: Palette.yellow, size: 6),
                  _SideSwatch(side: _side),
                  Flexible(
                    child: GestureDetector(
                      onTap: () => openUserProfile(context, player.nickname),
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
                ],
              ),
              const SizedBox(height: 3),
              // Scales down rather than overflowing: a rating chip beside a
              // status word does not fit half a 390px bar at its natural size,
              // and the seat status is the longer half. The wide bar already
              // does this with its own tag.
              FittedBox(
                fit: .scaleDown,
                alignment: Alignment.centerLeft,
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
                    if (_isBoardStrip) ...[
                      _CapturedRow(
                        gameState: _gameState,
                        side: _side,
                        right: false,
                      ),
                      if (active)
                        Text(
                          '· ${context.t.game.infoBar.toMove}',
                          style: AppText.statusLabel.copyWith(
                            color: Palette.yellowSoft,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        _Clock(
          gameState: _gameState,
          side: _side,
          phase: _phase,
          compact: true,
        ),
      ],
    );
  }
}

/// One player's strip, for a layout that seats them around the board instead of
/// stacking them inside the bar.
///
/// The phone's info bar keeps only its top row, so everything a player needs to
/// know about the other one — clock, rating, camera, captured material, whose
/// move it is — travels down here with them. Deliberately the same widget the
/// compact bar uses: two implementations of a player plate is how they drift.
class BoardPlayerStrip extends ConsumerWidget {
  const BoardPlayerStrip({
    super.key,
    required this._gameId,
    required this._side,
    this._isTight = false,
  });

  final String _gameId;
  final GameSide _side;
  final bool _isTight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;

    if (gameState?.lobbyGame == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: _CompactPlayer(
        gameId: _gameId,
        gameState: gameState!,
        phase: _phaseOf(gameState),
        side: _side,
        hidden: false,
        isTight: _isTight,
        isBoardStrip: true,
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

/// `.mgh-eye` — toggles local feed visibility in the compact bar. Recording and
/// publishing keep running; this only hides the tiles on the local screen.
class _HideButton extends StatelessWidget {
  const _HideButton({required this.hidden, required this.onTap});

  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;
    final color = hidden ? Palette.yellow : Palette.inkDim;

    return Material(
      color: Colors.transparent,
      borderRadius: AppRadii.brSm,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.brSm,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            border: Border.all(color: Palette.line),
            borderRadius: AppRadii.brSm,
          ),
          child: Row(
            mainAxisSize: .min,
            spacing: 5,
            children: [
              Icon(
                hidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 14,
                color: color,
              ),
              Text(
                hidden ? l10n.show : l10n.hide,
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
    required this._isCompact,
  });

  final String _gameId;
  final GameState _gameState;
  final _Phase _phase;
  final bool _isCompact;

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
                isCompact: _isCompact,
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
                isCompact: _isCompact,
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
    this._compact = false,
  });

  final GameState _gameState;
  final GameSide _side;
  final _Phase _phase;

  /// The small inline clock used in the compact info bar (no side tag).
  final bool _compact;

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

    if (_compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: active ? Palette.yellowFill08 : Palette.navy1,
          border: Border.all(
            color: active || won ? Palette.yellow : Palette.line,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          timeText,
          style: AppText.bodyStrong.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            height: 1,
            letterSpacing: -0.4,
            color: timeColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }

    return Container(
      // Finished plates show only the single-digit result, so they don't need
      // the live clock's width floor — keeping it would squeeze the player
      // plates past their avatar's minimum and overflow near the desktop/tablet
      // boundary (where the Rematch button also joins the row).
      constraints: BoxConstraints(minWidth: _phase == .finished ? 56 : 104),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
      decoration: BoxDecoration(
        color: won
            ? Palette.yellowFill20
            : active
            ? Palette.yellowFill08
            : _side == .white
            ? Palette.whiteSideOverlay
            : Palette.blackSideOverlay,
        border: Border.all(color: won ? Palette.yellow : Palette.line),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        mainAxisAlignment: .center,
        children: [
          Text(
            timeText,
            style: AppText.bodyStrong.copyWith(
              fontSize: _phase == .finished && !won ? 22 : 27,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
              height: 1,
              color: timeColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            (_side == .white ? l10n.white : l10n.black).toUpperCase(),
            style: AppText.label.copyWith(
              fontSize: 10,
              letterSpacing: 1.4,
              color: active ? Palette.yellow : Palette.inkFaint,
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
    required this._isCompact,
    this._right = false,
  });

  final String _gameId;
  final User? _player;
  final GameSide _side;
  final GameState _gameState;
  final _Phase _phase;
  final bool _isCompact;
  final bool _right;

  @override
  Widget build(BuildContext context) {
    if (_player == null) {
      return _WaitingCard(right: _right);
    }

    final active = _phase == .live && _gameState.currentSide == _side;
    final won = _phase == .finished && _gameState.winnerSide == _side;
    // On the compact tiers the camera tile replaces the avatar (the standalone
    // video panel is hidden there); on wider tiers the panel carries the feeds.
    final showsCamera = _isCompact && _gameState.lobbyGame?.recordable == true;

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 5, 8, 5),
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
      child: Row(
        textDirection: _right ? TextDirection.rtl : TextDirection.ltr,
        spacing: 9,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              boxShadow: active
                  ? const [
                      BoxShadow(color: Palette.yellowGlow, spreadRadius: 1.5),
                    ]
                  : null,
            ),
            child: showsCamera
                ? RecordingMiniTile(
                    gameId: _gameId,
                    nickname: _player.nickname,
                    isSpectator: _gameState.isSpectator,
                    isConnectable: canJoinRecordingRoom(_gameState.status),
                  )
                : TileAvatar(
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
                // Scale the identity line and the status tag down rather than
                // overflow when the plate is squeezed (narrow windows or the
                // global zoom shrinking the logical width).
                FittedBox(
                  fit: .scaleDown,
                  alignment: _right
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Row(
                    textDirection: _right
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    mainAxisSize: .min,
                    spacing: 6,
                    children: [
                      _SideSwatch(side: _side),
                      GestureDetector(
                        onTap: () => openUserProfile(context, _player.nickname),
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
                      _RatingChip(rating: _player.rating),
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
                      ? const _ToMoveTag()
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

class _ToMoveTag extends StatelessWidget {
  const _ToMoveTag();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 5,
      children: [
        const PulsingDot(color: Palette.yellow, size: 5),
        Text(
          context.t.game.infoBar.toMove.toUpperCase(),
          style: AppText.label.copyWith(
            fontSize: 9.5,
            letterSpacing: 1.1,
            color: Palette.yellowSoft,
          ),
        ),
      ],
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

/// Whether the player at this seat is actually ready to be recorded.
///
/// Was a constant green ✓ READY pinned to White, so a creator who took Black
/// got it drawn on the empty seat opposite them — and it said "ready" whatever
/// the camera was doing, which before the game starts is the one thing worth
/// knowing. Only the viewer's own seat can answer: the opponent has not joined
/// the room yet, so nothing here knows anything about their devices.
class _SeatStatusTag extends HookConsumerWidget {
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
    if (_gameState.isSpectator || _side != _gameState.ownSide) {
      return const SizedBox.shrink();
    }

    final l10n = context.t.game.infoBar;
    final readiness = useMediaReadiness(ref, _gameId);

    final (label, color, icon) = switch (readiness) {
      MediaReadiness(isDenied: true) => (
        l10n.noCamera,
        Palette.red,
        Icons.error_outline,
      ),
      MediaReadiness(isReady: true) => (l10n.ready, Palette.green, Icons.check),
      _ => (l10n.checkingCamera, Palette.caution, Icons.more_horiz),
    };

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

    return SizedBox(
      height: 16,
      child: Row(
        mainAxisSize: .min,
        textDirection: _right ? TextDirection.rtl : TextDirection.ltr,
        children: children,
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

enum _MenuAction { offerDraw, requestMoveBack }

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
    final l10n = context.t.game.infoBar;
    // Watch (not read) the notifier so the auto-dispose provider stays alive
    // for this widget's lifetime — otherwise the captured controller's Ref is
    // disposed before a delayed button tap (e.g. Cancel) runs.
    final controller = ref.watch(gameControllerProvider(_gameId).notifier);
    final isConfirmingResign = useState(false);

    return IntrinsicWidth(
      child: Column(
        mainAxisAlignment: .center,
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        spacing: 5,
        children: [
          switch (_phase) {
            .finished => _RematchControl(gameId: _gameId, gameState: gameState),
            .waiting => _CancelTableButton(gameId: _gameId),
            .live =>
              isConfirmingResign.value
                  ? _ResignConfirm(
                      onConfirm: () {
                        isConfirmingResign.value = false;
                        controller.resign();
                      },
                      onCancel: () => isConfirmingResign.value = false,
                    )
                  : _DangerButton(
                      icon: Icons.flag,
                      label: l10n.resign,
                      onPressed: () => isConfirmingResign.value = true,
                    ),
          },
          if (_phase == .live && !isConfirmingResign.value)
            PopupMenuButton<_MenuAction>(
              tooltip: '',
              color: Palette.navy3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
                side: const BorderSide(color: Palette.lineStrong),
              ),
              onSelected: (action) => switch (action) {
                .offerDraw => controller.offerDraw(),
                .requestMoveBack => controller.offerRevertMove(),
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _MenuAction.offerDraw,
                  child: _MenuRow(glyph: '½', label: l10n.offerDraw),
                ),
                PopupMenuItem(
                  value: _MenuAction.requestMoveBack,
                  child: _MenuRow(
                    icon: Icons.undo,
                    label: l10n.proposeMoveBack,
                  ),
                ),
              ],
              child: Container(
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: Palette.lineStrong),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.more_horiz,
                  size: 15,
                  color: Palette.inkDim,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({this._icon, this._glyph, required this._label});

  final IconData? _icon;
  final String? _glyph;
  final String _label;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        SizedBox(
          width: 18,
          child: _glyph != null
              ? Text(
                  _glyph,
                  textAlign: .center,
                  style: AppText.bodyStrong.copyWith(color: Palette.yellow),
                )
              : Icon(_icon, size: 16, color: Palette.yellow),
        ),
        Text(_label, style: AppText.bodyBold),
      ],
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

class _ResignConfirm extends StatelessWidget {
  const _ResignConfirm({required this.onConfirm, required this.onCancel});

  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.infoBar;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 5,
      children: [
        Text(
          l10n.resignConfirm,
          textAlign: .center,
          style: AppText.label.copyWith(fontSize: 11.5, color: Palette.red),
        ),
        _DangerButton(
          icon: Icons.flag,
          label: l10n.resignConfirmYes,
          onPressed: onConfirm,
        ),
        TextButton(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            minimumSize: const Size.fromHeight(32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: AppText.label.copyWith(fontSize: 11.5, letterSpacing: 0),
          ),
          onPressed: onCancel,
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}

/// The finished board's one control, and what it does depends on whether an
/// offer is standing: this player's own can be withdrawn, the opponent's can be
/// taken up. It used to send OFFER regardless, which the server refuses while
/// an offer stands — so after closing the result card a player had a button
/// that did nothing. An aborted board has none: the abort already refunded the
/// stakes and took its commission, and the server refuses a rematch there.
class _RematchControl extends ConsumerWidget {
  const _RematchControl({required this._gameId, required this._gameState});

  final String _gameId;
  final GameState _gameState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // An aborted board is not replayed, and neither is an arena one: the
    // arena pairs both players again (GR-ROUND-09).
    if (_gameState.status == .aborted ||
        _gameState.lobbyGame?.type == .tournament) {
      return const SizedBox.shrink();
    }

    final l10n = context.t.game;
    final controller = ref.watch(gameControllerProvider(_gameId).notifier);
    final nickname = ref.watch(currentUserProvider).value?.nickname;
    final isMyOffer = nickname != null && _gameState.offerNickname == nickname;

    // Offering or accepting a staked rematch puts the stake up again; say what
    // is missing instead of offering a button the server would refuse.
    // Withdrawing an offer of one's own costs nothing.
    final block = isMyOffer && _gameState.rematchOffered
        ? null
        : watchRematchStakeBlock(ref, _gameState);

    if (block != null) {
      return switch (block) {
        RematchShortOfStake(:final shortfall) => _AmberButton(
          icon: Icons.add,
          label: context.t.game.rematchStake.needMoreShort(
            amount: formatMoneyNoTrailingZeroes(shortfall),
          ),
          onPressed: () => WalletDepositRoute(
            amount: shortfall.amount.toDecimal().toDouble(),
          ).push<void>(context),
        ),
        RematchMoneyPaused() => _AmberButton(
          icon: Icons.pause,
          label: context.t.game.rematchStake.pausedShort,
          onPressed: null,
        ),
      };
    }

    if (!_gameState.rematchOffered) {
      return _AmberButton(
        icon: Icons.refresh,
        label: l10n.rematch,
        onPressed: controller.offerRematch,
      );
    }

    if (isMyOffer) {
      return _AmberButton(
        icon: Icons.undo,
        label: l10n.rematchWithdraw,
        onPressed: controller.declineRematch,
      );
    }

    return _AmberButton(
      icon: Icons.check,
      label: l10n.rematchAccept,
      onPressed: controller.acceptRematch,
    );
  }
}

class _AmberButton extends StatelessWidget {
  const _AmberButton({
    required this._icon,
    required this._label,
    required this._onPressed,
  });

  final IconData _icon;
  final String _label;

  /// Null draws the button disabled — a rematch money play is paused for.
  final VoidCallback? _onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: Palette.yellowBright,
        foregroundColor: Palette.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size.fromHeight(32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        textStyle: AppText.label.copyWith(fontSize: 12, letterSpacing: 0),
      ),
      icon: Icon(_icon, size: 14, color: Palette.onPrimary),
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
    final game = _gameState.lobbyGame;

    final counts = [game?.whitePlayer?.id, game?.blackPlayer?.id].nonNulls
        .map((id) => ref.watch(followCountsProvider(id)).value?.followers)
        .toList();

    final isKnown = counts.isNotEmpty && counts.every((count) => count != null);

    final total = counts.nonNulls.fold(0, (sum, count) => sum + count);

    return _Stat(
      value: isKnown ? total.toString() : '—',
      label: l10n.followers,
      leading: const Icon(
        Icons.person_outline,
        size: 15,
        color: Palette.yellow,
      ),
    );
  }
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

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/game_enum_extensions.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_rating_icon.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_variant_icon.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/piece_icon.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

enum _Phase { waiting, live, finished }

_Phase _phaseOf(GameState gameState) => switch (gameState.status) {
  .waitingForOpponent => .waiting,
  .aborted ||
  .drawn ||
  .finished ||
  .givenUp ||
  .timedOut ||
  .resigned => .finished,
  _ => .live,
};

/// The game page's top panel: game meta, players with clocks and controls,
/// and the audience stats.
class InfoBar extends ConsumerWidget {
  const InfoBar({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));

    return gameStateAsync.maybeWhen(
      data: (gameState) => _Bar(gameId: gameId, gameState: gameState),
      orElse: () => const SizedBox(
        height: 100,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.gameId, required this.gameState});

  final String gameId;
  final GameState gameState;

  @override
  Widget build(BuildContext context) {
    final phase = _phaseOf(gameState);
    final wide = MediaQuery.of(context).size.width >= 1100;

    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.navy3, Palette.navy2],
        ),
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 14,
        children: [
          if (wide)
            Expanded(
              child: _MetaZone(gameState: gameState, phase: phase),
            ),
          Expanded(
            flex: 2,
            child: _PlayersZone(
              gameId: gameId,
              gameState: gameState,
              phase: phase,
            ),
          ),
          if (wide) Expanded(child: _StatsZone(gameState: gameState)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Zone 1 — game meta
// ---------------------------------------------------------------------------

class _MetaZone extends StatelessWidget {
  const _MetaZone({required this.gameState, required this.phase});

  final GameState gameState;
  final _Phase phase;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.infoBar;
    final game = gameState.lobbyGame!;
    final timeText = game.timeLimit == .limited
        ? l10n.timeControl(
            minutes: formatDurationInFractionalMins(game.time),
            seconds: game.timeIncrement.inSeconds,
          )
        : l10n.noLimit;
    final ratingText = game.rating == .rated ? l10n.rated : l10n.casual;
    final statusText = switch (phase) {
      .waiting => l10n.waiting,
      .live => l10n.playingNow,
      .finished => l10n.finished,
    };

    return Row(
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
        Flexible(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                '${game.variant.label(context)} · $timeText',
                style: AppText.captionStrong,
                overflow: .ellipsis,
              ),
              Text(
                '$ratingText · $statusText',
                style: AppText.statusLabel.copyWith(color: Palette.inkDim),
                overflow: .ellipsis,
              ),
            ],
          ),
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
    required this.gameId,
    required this.gameState,
    required this.phase,
  });

  final String gameId;
  final GameState gameState;
  final _Phase phase;

  @override
  Widget build(BuildContext context) {
    final game = gameState.lobbyGame!;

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
            _Clock(gameState: gameState, side: .white, phase: phase),
            Expanded(
              child: _PlayerSide(
                player: game.whitePlayer,
                side: .white,
                gameState: gameState,
                phase: phase,
              ),
            ),
            _CenterBadge(gameState: gameState),
            Expanded(
              child: _PlayerSide(
                player: game.blackPlayer,
                side: .black,
                gameState: gameState,
                phase: phase,
                right: true,
              ),
            ),
            if (!gameState.isSpectator)
              _Controls(gameId: gameId, gameState: gameState, phase: phase),
            _Clock(gameState: gameState, side: .black, phase: phase),
          ],
        ),
      ),
    );
  }
}

class _Clock extends HookWidget {
  const _Clock({
    required this.gameState,
    required this.side,
    required this.phase,
  });

  final GameState gameState;
  final GameSide side;
  final _Phase phase;

  static String _fmt(Duration d) {
    final h = d.inHours;
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');

    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.infoBar;
    final limited = gameState.lobbyGame!.timeLimit == .limited;
    final active = phase == .live && gameState.currentSide == side;
    final won = phase == .finished && gameState.winnerSide == side;
    final drawn = gameState.status == .drawn;
    final baseTime = side == .white
        ? gameState.whitePlayerTime
        : gameState.blackPlayerTime;
    final since = gameState.timersUpdatedAt ?? gameState.receivedAt;

    final remaining = useState(baseTime);

    useEffect(() {
      remaining.value = baseTime;

      return null;
    }, [baseTime, active]);

    useInterval(
      () {
        final left = baseTime - DateTime.now().difference(since);

        remaining.value = left.isNegative ? Duration.zero : left;
      },
      active && limited && remaining.value > Duration.zero
          ? const Duration(milliseconds: 500)
          : Duration.zero,
    );

    final low =
        phase == .live &&
        limited &&
        remaining.value < const Duration(seconds: 60);
    final timeText = switch (phase) {
      .finished => won ? '1' : (drawn ? '½' : '0'),
      _ => limited ? _fmt(remaining.value) : '∞',
    };
    final timeColor = won
        ? Palette.yellow
        : low
        ? Palette.red
        : phase == .finished
        ? Palette.inkDim
        : active
        ? Palette.yellow
        : Palette.ink;

    return Container(
      constraints: const BoxConstraints(minWidth: 104),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
      decoration: BoxDecoration(
        color: won
            ? Palette.yellowFill20
            : active
            ? Palette.yellowFill08
            : side == .white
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
              fontSize: phase == .finished && !won ? 22 : 27,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
              height: 1,
              color: timeColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            (side == .white ? l10n.white : l10n.black).toUpperCase(),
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
    required this.player,
    required this.side,
    required this.gameState,
    required this.phase,
    this.right = false,
  });

  final User? player;
  final GameSide side;
  final GameState gameState;
  final _Phase phase;
  final bool right;

  @override
  Widget build(BuildContext context) {
    if (player == null) {
      return const _WaitingCard();
    }

    final active = phase == .live && gameState.currentSide == side;
    final won = phase == .finished && gameState.winnerSide == side;

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 5, 8, 5),
      decoration: BoxDecoration(
        color: side == .white
            ? Palette.whiteSideOverlay
            : Palette.blackSideOverlay,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active ? Palette.lineStrong : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        textDirection: right ? TextDirection.rtl : TextDirection.ltr,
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
            child: TileAvatar(name: player!.nickname, size: 38),
          ),
          Expanded(
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: right ? .end : .start,
              children: [
                Row(
                  textDirection: right ? TextDirection.rtl : TextDirection.ltr,
                  spacing: 6,
                  children: [
                    _SideSwatch(side: side),
                    Flexible(
                      child: Text(
                        player!.nickname,
                        style: AppText.captionStrong,
                        overflow: .ellipsis,
                      ),
                    ),
                    _RatingChip(rating: player!.rating ?? 1500),
                  ],
                ),
                const SizedBox(height: 4),
                if (phase == .waiting)
                  const _ReadyTag()
                else if (won)
                  const _WinnerTag()
                else if (active)
                  const _ToMoveTag()
                else
                  Align(
                    alignment: right
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: FittedBox(
                      fit: .scaleDown,
                      child: _CapturedRow(
                        gameState: gameState,
                        side: side,
                        right: right,
                      ),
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
  const _SideSwatch({required this.side});

  final GameSide side;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: side == .white ? Palette.ink : Palette.navy2,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(
          color: side == .white ? Palette.navy1 : Palette.inkFaint,
        ),
      ),
    );
  }
}

class _RatingChip extends StatelessWidget {
  const _RatingChip({required this.rating});

  final int rating;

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
        rating.toString(),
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
        Container(
          width: 5,
          height: 5,
          decoration: const BoxDecoration(
            color: Palette.yellow,
            shape: .circle,
          ),
        ),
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

class _ReadyTag extends StatelessWidget {
  const _ReadyTag();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 4,
      children: [
        const Icon(Icons.check, size: 13, color: Palette.green),
        Text(
          context.t.game.infoBar.ready,
          style: AppText.label.copyWith(fontSize: 9.5, color: Palette.green),
        ),
      ],
    );
  }
}

class _CapturedRow extends StatelessWidget {
  const _CapturedRow({
    required this.gameState,
    required this.side,
    required this.right,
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

  final GameState gameState;
  final GameSide side;
  final bool right;

  int _countCapturedPiecesOfType(Piece piece) {
    final pieceCount = gameState.capturedPieces.get(piece) ?? 0;
    final oppositePieceCount =
        gameState.capturedPieces.get(piece.opposite) ?? 0;

    return pieceCount < oppositePieceCount
        ? 0
        : pieceCount - oppositePieceCount;
  }

  @override
  Widget build(BuildContext context) {
    final children = _capturablePieces[side]!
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
        textDirection: right ? TextDirection.rtl : TextDirection.ltr,
        children: children,
      ),
    );
  }
}

class _WaitingCard extends StatelessWidget {
  const _WaitingCard();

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
        spacing: 9,
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          Expanded(
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .start,
              children: [
                Text(
                  l10n.waitingForOpponent,
                  style: AppText.captionStrong,
                  overflow: .ellipsis,
                ),
                Text(
                  l10n.matchingSub,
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
  const _CenterBadge({required this.gameState});

  final GameState gameState;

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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            border: Border.all(color: Palette.lineStrong),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            '${gameState.whitePlayerScore} – ${gameState.blackPlayerScore}',
            style: AppText.label.copyWith(
              fontSize: 11.5,
              letterSpacing: 0,
              fontFeatures: const [FontFeature.tabularFigures()],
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

class _Controls extends ConsumerWidget {
  const _Controls({
    required this.gameId,
    required this.gameState,
    required this.phase,
  });

  final String gameId;
  final GameState gameState;
  final _Phase phase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.infoBar;
    final controller = ref.read(gameControllerProvider(gameId).notifier);

    return IntrinsicWidth(
      child: Column(
        mainAxisAlignment: .center,
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        spacing: 5,
        children: [
          switch (phase) {
            .finished => _AmberButton(
              icon: Icons.refresh,
              label: context.t.game.rematch,
              onPressed: controller.offerRematch,
            ),
            .waiting => _DangerButton(
              icon: Icons.close,
              label: l10n.cancel,
              onPressed: controller.abort,
            ),
            .live => _DangerButton(
              icon: Icons.flag,
              label: l10n.resign,
              onPressed: controller.resign,
            ),
          },
          if (phase == .live)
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
  const _MenuRow({this.icon, this.glyph, required this.label});

  final IconData? icon;
  final String? glyph;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        SizedBox(
          width: 18,
          child: glyph != null
              ? Text(
                  glyph!,
                  textAlign: .center,
                  style: AppText.bodyStrong.copyWith(color: Palette.yellow),
                )
              : Icon(icon, size: 16, color: Palette.yellow),
        ),
        Text(label, style: AppText.bodyBold),
      ],
    );
  }
}

class _DangerButton extends StatelessWidget {
  const _DangerButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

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
      icon: Icon(icon, size: 13, color: Palette.red),
      label: Text(label),
      onPressed: onPressed,
    );
  }
}

class _AmberButton extends StatelessWidget {
  const _AmberButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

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
      icon: Icon(icon, size: 14, color: Palette.onPrimary),
      label: Text(label),
      onPressed: onPressed,
    );
  }
}

// ---------------------------------------------------------------------------
// Zone 3 — audience stats
// ---------------------------------------------------------------------------

class _StatsZone extends StatelessWidget {
  const _StatsZone({required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.infoBar;

    return Row(
      mainAxisAlignment: .end,
      spacing: 26,
      children: [
        _Stat(
          value: formatMoneyNoTrailingZeroes(gameState.lobbyGame!.bet),
          label: l10n.betPool,
          leading: const Coin(size: 15),
        ),
        _Stat(
          value: gameState.viewers.toString(),
          label: l10n.viewers,
          leading: const Icon(Icons.group, size: 15, color: Palette.yellow),
        ),
        _Stat(
          value: gameState.bets.toString(),
          label: l10n.betsPlaced,
          leading: const Icon(Icons.person, size: 15, color: Palette.yellow),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    required this.leading,
  });

  final String value;
  final String label;
  final Widget leading;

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
            leading,
            Text(
              value,
              style: AppText.bodyStrong.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        Text(label, style: AppText.statusLabel.copyWith(color: Palette.inkDim)),
      ],
    );
  }
}

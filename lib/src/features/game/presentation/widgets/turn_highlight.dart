import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/seat_order.dart';

// Whose move it is, as a colour that moves from one player to the other
// (EG-809): the strip of the side to move is tinted gold with a gold edge, its
// clock filled gold, and the board glows on the edge nearest it; the side that
// waits steps back. Text alone — a "· to move" in the strip, a pill under the
// board — was read by nobody who was not already looking for it.

/// How long the colour takes to cross from one player to the other.
const turnSwitchDuration = Duration(milliseconds: 220);

/// How far a waiting player's strip steps back. Never its clock: low time is
/// red whoever is to move, and dimming it would hide exactly that.
const waitingOpacity = 0.6;

/// [turnSwitchDuration], or none at all when the device asks for reduced
/// motion — the colour then jumps.
Duration turnSwitchDurationOf(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : turnSwitchDuration;

/// How a live clock's plate is drawn, in order of precedence: low time wins
/// over the turn, so a running clock that is short of time is red rather than
/// gold, and a waiting one short of time keeps its red figures.
enum ClockFace {
  /// Running, filled gold with navy figures.
  lit,

  /// Running and low on time, filled red with navy figures.
  urgent,

  /// Waiting, outlined with grey figures.
  idle,

  /// Waiting and low on time, outlined with red figures.
  idleLow;

  static ClockFace of({required bool isToMove, required bool isLow}) =>
      switch ((isToMove, isLow)) {
        (true, true) => urgent,
        (true, false) => lit,
        (false, true) => idleLow,
        (false, false) => idle,
      };

  /// The plate's fill, against [idleFill] for a clock that waits.
  Color fill(Color idleFill) => switch (this) {
    lit => Palette.yellow,
    urgent => Palette.red,
    idle || idleLow => idleFill,
  };

  Color get border => switch (this) {
    lit => Palette.yellow,
    urgent => Palette.red,
    idle => Palette.line,
    idleLow => Palette.redBorder,
  };

  Color get digits => switch (this) {
    lit || urgent => Palette.navy1,
    idle => Palette.inkDim,
    idleLow => Palette.red,
  };
}

/// A player's strip, tinted gold with a gold bar at its start edge while
/// [_isLit] — fading in and out over [turnSwitchDuration], so when the turn
/// passes the eye follows the colour across.
///
/// The tint is painted [_bleed] beyond the strip's own box, into the padding
/// around it, so lighting a strip moves nothing in it: the avatars keep the
/// line they share with the board's edge.
class TurnSurface extends StatelessWidget {
  const TurnSurface({
    super.key,
    required this._isLit,
    required this._child,
    this._bleed = EdgeInsets.zero,
    this._edgeDirection,
    this._radius = 10,
  });

  /// The width of the gold bar at the start edge.
  static const double edgeWidth = 4;

  final bool _isLit;
  final Widget _child;
  final EdgeInsets _bleed;

  /// The direction whose start the bar sits at; the ambient one when null.
  /// The wide header's plates pass their own, being mirrored by hand.
  final TextDirection? _edgeDirection;

  final double _radius;

  @override
  Widget build(BuildContext context) {
    final isLeft =
        (_edgeDirection ?? Directionality.of(context)) == TextDirection.ltr;

    final radius = BorderRadius.circular(_radius);

    return TweenAnimationBuilder<double>(
      tween: Tween(end: _isLit ? 1 : 0),
      duration: turnSwitchDurationOf(context),
      curve: Curves.easeOut,
      child: _child,
      builder: (context, level, child) => Stack(
        // The strip lays out as if the surface were not there.
        fit: .passthrough,
        clipBehavior: .none,
        children: [
          Positioned(
            left: -_bleed.left,
            right: -_bleed.right,
            top: -_bleed.top,
            bottom: -_bleed.bottom,
            child: DecoratedBox(
              key: E2eKeys.gameTurnTint,
              decoration: BoxDecoration(
                color: Palette.yellowFill25.withValues(
                  alpha: Palette.yellowFill25.a * level,
                ),
                borderRadius: radius,
              ),
              child: Align(
                alignment: isLeft
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: FractionallySizedBox(
                  heightFactor: 1,
                  child: Container(
                    width: edgeWidth,
                    decoration: BoxDecoration(
                      color: Palette.yellow.withValues(alpha: level),
                      borderRadius: isLeft
                          ? BorderRadius.horizontal(left: radius.topLeft)
                          : BorderRadius.horizontal(right: radius.topRight),
                    ),
                  ),
                ),
              ),
            ),
          ),
          child!,
        ],
      ),
    );
  }
}

/// [_child] stepped back while it is the other player's move.
class TurnDim extends StatelessWidget {
  const TurnDim({super.key, required this._isDimmed, required this._child});

  final bool _isDimmed;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _isDimmed ? waitingOpacity : 1,
      duration: turnSwitchDurationOf(context),
      curve: Curves.easeOut,
      child: _child,
    );
  }
}

/// The gold ring around the avatar of the player to move.
class TurnRing extends StatelessWidget {
  const TurnRing({
    super.key,
    required this._isLit,
    required this._child,
    this._radius = 8,
  });

  final bool _isLit;
  final Widget _child;
  final double _radius;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: turnSwitchDurationOf(context),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: [
          BoxShadow(
            color: _isLit
                ? Palette.yellow
                : Palette.yellow.withValues(alpha: 0),
            spreadRadius: 2,
          ),
        ],
      ),
      child: _child,
    );
  }
}

/// "Your move", "Thinking…" or "to move", beside a softly pulsing dot, in the
/// strip of the player to move.
class TurnTag extends StatelessWidget {
  const TurnTag({super.key, required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 5,
      children: [
        const PulsingDot(color: Palette.yellow, size: 6),
        Text(
          _label,
          maxLines: 1,
          style: AppText.statusLabel.copyWith(
            color: Palette.yellow,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// A thin gold glow along the board's edge nearest the player to move — the
/// top edge when it is the player across the board, the bottom one when it is
/// the player nearest the viewer. A child of the board's `Stack`, over the
/// squares; it takes no touches.
class BoardTurnGlow extends ConsumerWidget {
  const BoardTurnGlow({super.key, required this._gameId});

  /// How far into the board the glow fades out.
  static const double depth = 12;

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;
    final side = gameState?.currentSide;

    if (gameState == null ||
        side == null ||
        !(gameState.status?.isLive ?? false)) {
      return const SizedBox.shrink();
    }

    final seats = seatsFor(
      own: gameState.isSpectator ? null : gameState.ownSide,
      isFlipped: ref.watch(boardFlippedProvider(_gameId)),
    );

    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(boardCornerRadius),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: depth,
              child: _EdgeGlow(
                glowKey: E2eKeys.gameBoardTurnGlowTop,
                isLit: side == seats.top,
                begin: Alignment.topCenter,
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: depth,
              child: _EdgeGlow(
                glowKey: E2eKeys.gameBoardTurnGlowBottom,
                isLit: side == seats.bottom,
                begin: Alignment.bottomCenter,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EdgeGlow extends StatelessWidget {
  const _EdgeGlow({
    required this._glowKey,
    required this._isLit,
    required this._begin,
  });

  final Key _glowKey;
  final bool _isLit;
  final Alignment _begin;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      key: _glowKey,
      opacity: _isLit ? 1 : 0,
      duration: turnSwitchDurationOf(context),
      curve: Curves.easeOut,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: _begin,
            end: -_begin,
            colors: [
              Palette.yellow.withValues(alpha: 0.75),
              Palette.yellow.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

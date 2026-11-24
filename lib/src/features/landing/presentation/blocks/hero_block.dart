import 'dart:async';

import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';
import 'package:playchess2earn/src/features/running_games/integration/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

/// The hero: the value proposition on the left, and a real ongoing money game
/// on the right — pulled from the public live-games snapshot.
///
/// Only once the feed has answered with no board, or failed, does the right
/// side fall back to a replayed opening, labelled as a replay: a spinner that
/// never resolves reads as a broken page, and a scripted game with names and a
/// LIVE chip would be a lie.
class HeroBlock extends ConsumerWidget {
  const HeroBlock({super.key, required this._onStart, required this._onWatch});

  final VoidCallback _onStart;
  final VoidCallback _onWatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(liveGamesProvider);

    final featured = feed.value
        ?.where((g) => g.id != null && g.fen != null)
        .firstOrNull;

    final visual = _HeroBoard(
      game: featured,
      hasFeedAnswered: feed.hasValue || feed.hasError,
    );

    return LandingSection(
      maxWidth: 1280,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(.85, -1),
          radius: 1.2,
          colors: [Palette.yellowFill12, Palette.navy1],
          stops: [0, .55],
        ),
      ),
      child: AdaptiveArea(
        at: Breakpoints.desktop,
        narrow: (_) => Column(
          crossAxisAlignment: .stretch,
          children: [
            _HeroCopy(onStart: _onStart, onWatch: _onWatch, isStacked: true),
            const SizedBox(height: 40),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: visual,
              ),
            ),
          ],
        ),
        wide: (_) => Row(
          crossAxisAlignment: .center,
          children: [
            Expanded(
              flex: 6,
              child: _HeroCopy(
                onStart: _onStart,
                onWatch: _onWatch,
                isStacked: false,
              ),
            ),
            const SizedBox(width: 56),
            SizedBox(width: 420, child: visual),
          ],
        ),
      ),
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({
    required this.onStart,
    required this.onWatch,
    required this.isStacked,
  });

  final VoidCallback onStart;
  final VoidCallback onWatch;

  /// Told, not measured: the headline follows the layout the hero chose, and
  /// the copy column is narrower than the rung even when the hero is wide.
  final bool isStacked;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.hero;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment: .center,
          children: [
            LandingEyebrow(label: t.eyebrow),
            _BetaBadge(label: t.beta, note: t.betaNote),
          ],
        ),
        const SizedBox(height: 22),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: t.titleLead),
              goldSpan(t.titleAccent),
            ],
          ),
          style: AppText.display.copyWith(
            fontSize: isStacked ? 44 : 78,
            height: 1,
          ),
        ),
        const SizedBox(height: 22),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(
            t.subtitle,
            style: AppText.bodyDim.copyWith(fontSize: 17, height: 1.6),
          ),
        ),
        const SizedBox(height: 28),
        LandingCtaButtons(
          startLabel: t.ctaStart,
          watchLabel: t.ctaWatch,
          onStart: onStart,
          onWatch: onWatch,
        ),
        const SizedBox(height: 34),
        _TrustStrip(
          items: [
            (Icons.workspace_premium_outlined, t.trustSkill),
            (Icons.lock_outline, t.trustEscrow),
            (Icons.monetization_on_outlined, t.trustPayouts),
            (Icons.shield_outlined, t.trustAge),
          ],
        ),
      ],
    );
  }
}

/// "BETA · Registration is open" (EG-816): the site is a beta anybody may
/// join, not a closed one.
class _BetaBadge extends StatelessWidget {
  const _BetaBadge({required this._label, required this._note});

  final String _label;
  final String _note;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 8,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: Palette.yellowFill12,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
            border: Border.all(color: Palette.lineStrong),
          ),
          child: Text(
            _label.toUpperCase(),
            style: AppText.label.copyWith(color: Palette.yellow),
          ),
        ),
        Flexible(child: Text(_note, style: AppText.captionMedium)),
      ],
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip({required this._items});

  final List<(IconData, String)> _items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 22,
      runSpacing: 12,
      children: [
        for (final (icon, label) in _items)
          Row(
            mainAxisSize: .min,
            children: [
              Icon(icon, size: 16, color: Palette.yellow),
              const SizedBox(width: 8),
              Flexible(child: Text(label, style: AppText.captionMedium)),
            ],
          ),
      ],
    );
  }
}

class _HeroBoard extends StatelessWidget {
  const _HeroBoard({required this._game, required this._hasFeedAnswered});

  final GameState? _game;

  /// The feed has said something — boards, none, or a failure — so a missing
  /// board is the answer rather than the wait for one.
  final bool _hasFeedAnswered;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.hero;
    final game = _game;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (game != null)
          LiveGameCard(key: ValueKey(game.id), snapshot: game)
        else if (_hasFeedAnswered)
          const _ReplayBoard()
        else
          const _HeroBoardPlaceholder(),
        Positioned(left: -10, bottom: -14, child: _FairPlayChip(label: t.chip)),
      ],
    );
  }
}

class _HeroBoardPlaceholder extends StatelessWidget {
  const _HeroBoardPlaceholder();

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      radius: const BorderRadius.all(Radius.circular(16)),
      padding: const EdgeInsets.all(14),
      child: AspectRatio(
        aspectRatio: 1,
        child: Center(
          child: Column(
            mainAxisSize: .min,
            children: [
              const BrandMark(),
              const SizedBox(height: 14),
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Palette.yellow,
                ),
              ),
              const SizedBox(height: 14),
              Text(context.t.landing.hero.findingBoard, style: AppText.caption),
            ],
          ),
        ),
      ),
    );
  }
}

/// One frame of the replay: the position, the move that made it and how that
/// move is written. The first frame is the starting position, with no move.
typedef _ReplayFrame = ({String fen, Move? move, String? notation});

/// The mockup's hero line (`landing-demos.jsx` `LIVE_MOVES`): a quiet Italian
/// Game, twelve plies deep.
const List<String> _italianGame = [
  'e2e4',
  'e7e5',
  'g1f3',
  'b8c6',
  'f1c4',
  'f8c5',
  'b1c3',
  'g8f6',
  'd2d3',
  'd7d6',
  'c1g5',
  'c8g4',
];

/// How long each position of the replay stays up (the mockup's 1600 ms).
const Duration _replayStep = Duration(milliseconds: 1600);

/// Played out once by the rules engine, so every position is a legal one and
/// every move is written the way a chess reader expects.
final List<_ReplayFrame> _replayFrames = _playOut(_italianGame);

List<_ReplayFrame> _playOut(List<String> line) {
  dc.Position position = dc.Chess.initial;
  final frames = <_ReplayFrame>[
    (fen: position.fen, move: null, notation: null),
  ];

  // Each ply is played on the position the one before it left, so this is a
  // chain rather than a map over the line.
  for (final (index, uci) in line.indexed) {
    final move = dc.NormalMove.fromUci(uci);
    final (next, san) = position.makeSan(move);
    final number = index ~/ 2 + 1;

    position = next;
    frames.add((
      fen: position.fen,
      move: Move(from: move.from.name, to: move.to.name, uci: uci, san: san),
      notation: index.isEven ? '$number. $san' : '$number… $san',
    ));
  }

  return frames;
}

/// The fallback board: the Italian Game replayed on a loop, the move just
/// played over the board and a line under it saying no game is live.
///
/// Deliberately not dressed as a game — no players, clocks, pot or LIVE chip —
/// so it cannot be taken for one.
class _ReplayBoard extends HookWidget {
  const _ReplayBoard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.hero;
    final frameIndex = useState(0);

    // Cancelled with the widget, so a live board arriving — or a test ending —
    // leaves no timer behind.
    useEffect(() {
      final timer = Timer.periodic(_replayStep, (_) {
        frameIndex.value = (frameIndex.value + 1) % _replayFrames.length;
      });

      return timer.cancel;
    }, const []);

    final frame = _replayFrames[frameIndex.value];

    return SurfaceCard(
      radius: const BorderRadius.all(Radius.circular(16)),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Expanded(child: Text(t.replayTitle, style: AppText.bodyStrong)),
              Text(
                frame.notation ?? t.replayStart,
                style: AppText.captionStrong.copyWith(color: Palette.inkDim),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 1,
            child: RawBoard(
              gameState: GameState(
                receivedAt: DateTime.fromMillisecondsSinceEpoch(0),
                fen: frame.fen,
                lastMove: frame.move,
              ),
              isPreview: true,
            ),
          ),
          const SizedBox(height: 12),
          Text(t.replayNote, style: AppText.caption),
        ],
      ),
    );
  }
}

class _FairPlayChip extends StatelessWidget {
  const _FairPlayChip({required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.lineStrong),
        boxShadow: surfaceShadow,
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 15,
            color: Palette.green,
          ),
          const SizedBox(width: 8),
          Text(_label, style: AppText.captionStrong),
        ],
      ),
    );
  }
}

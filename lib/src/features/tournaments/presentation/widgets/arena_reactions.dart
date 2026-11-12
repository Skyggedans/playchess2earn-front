import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/arena_reaction.dart';

/// How a reaction is drawn, on its button and in the air.
///
/// Material glyphs rather than emoji: an emoji on the web is a colour font
/// fetched on first use, and a reaction that arrives as an empty box for the
/// first second is worse than a plainer mark that is always there.
(IconData, Color) _lookOf(ArenaReaction reaction) => switch (reaction) {
  .fire => (Icons.local_fire_department_rounded, Palette.red),
  .clap => (Icons.celebration_rounded, Palette.yellow),
  .wow => (Icons.auto_awesome_rounded, Palette.blueBright),
  .gg => (Icons.handshake_rounded, Palette.green),
};

/// The four reactions, as buttons.
///
/// A tap sends and draws nothing itself: the reaction comes back on the topic
/// with everyone else's, so what the sender sees is what the room saw — and a
/// tap the server dropped as one too many simply does not appear.
class ArenaReactionBar extends ConsumerWidget {
  const ArenaReactionBar({
    super.key,
    required this._tournamentId,
    required this._onSignIn,
  });

  final String _tournamentId;

  /// Where a guest's tap goes: a reaction needs somebody to charge it to.
  final VoidCallback _onSignIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.stage;
    final isSignedIn = ref.watch(sessionAccessTokenProvider) != null;

    Future<void> send(ArenaReaction reaction) async {
      try {
        await ref
            .read(sendArenaReactionUseCaseProvider)
            .call(tournamentId: _tournamentId, reaction: reaction);
      } catch (_) {
        // A reaction that did not get through is not worth an error on screen:
        // the arena may have ended under the finger.
      }
    }

    return Row(
      mainAxisAlignment: .center,
      children: ArenaReaction.values
          .map(
            (reaction) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _ReactionButton(
                reaction: reaction,
                label: switch (reaction) {
                  .fire => t.reactFire,
                  .clap => t.reactClap,
                  .wow => t.reactWow,
                  .gg => t.reactGg,
                },
                onTap: isSignedIn ? () => send(reaction) : _onSignIn,
              ),
            ),
          )
          .toList(),
    );
  }
}

class _ReactionButton extends StatelessWidget {
  const _ReactionButton({
    required this.reaction,
    required this.label,
    required this.onTap,
  });

  final ArenaReaction reaction;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = _lookOf(reaction);

    return Tooltip(
      message: label,
      child: Material(
        color: Palette.navy3,
        shape: const CircleBorder(side: BorderSide(color: Palette.line)),
        clipBehavior: .antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, size: 20, color: tone, semanticLabel: label),
          ),
        ),
      ),
    );
  }
}

/// One reaction in the air.
class _Flying {
  const _Flying({required this.id, required this.reaction, required this.x});

  final int id;
  final ArenaReaction reaction;

  /// Where along the width it rises, 0 to 1.
  final double x;
}

/// The reactions of everyone watching, rising over whatever this is laid on.
///
/// Sized by its parent and transparent to the pointer, so it can sit over the
/// board without taking a tap from it.
class ArenaReactionRain extends HookConsumerWidget {
  const ArenaReactionRain({super.key, required this._tournamentId});

  final String _tournamentId;

  /// On every reaction in the air — what a test counts.
  static const riserKey = ValueKey('arena-reaction-riser');

  /// A room that all taps at once is a wall of glyphs; past this the oldest
  /// gives way to the newest.
  static const int _maxInAir = 18;

  static const _flight = Duration(milliseconds: 2200);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flying = useState(const <_Flying>[]);
    final nextId = useRef(0);
    final random = useMemoized(Random.new);

    ref.listen(arenaReactionsProvider(_tournamentId), (_, next) {
      final arrived = next.value;

      if (arrived == null || next.isLoading) return;

      final arrival = _Flying(
        id: nextId.value++,
        reaction: arrived.reaction,
        // Kept off the edges so a glyph is never half outside the board.
        x: 0.1 + random.nextDouble() * 0.8,
      );

      final inAir = [...flying.value, arrival];

      flying.value = inAir.length > _maxInAir
          ? inAir.sublist(inAir.length - _maxInAir)
          : inAir;
    });

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          clipBehavior: .none,
          children: flying.value
              .map(
                (it) => _Riser(
                  key: ValueKey(it.id),
                  flying: it,
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  duration: _flight,
                  onLanded: () => flying.value = flying.value
                      .where((other) => other.id != it.id)
                      .toList(),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

/// A glyph that rises from the bottom edge and fades on the way.
class _Riser extends StatelessWidget {
  const _Riser({
    super.key,
    required this.flying,
    required this.width,
    required this.height,
    required this.duration,
    required this.onLanded,
  });

  final _Flying flying;
  final double width;
  final double height;
  final Duration duration;
  final VoidCallback onLanded;

  static const double _size = 30;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = _lookOf(flying.reaction);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOut,
      onEnd: onLanded,
      builder: (context, value, child) => Positioned(
        left: flying.x * width - _size / 2,
        // Two thirds of the way up, then gone: it should cross the board, not
        // leave it.
        bottom: value * height * 0.66,
        child: Opacity(
          // Full for the first half of the flight, then out.
          opacity: value < 0.5 ? 1 : (1 - value) * 2,
          child: Transform.scale(scale: 0.8 + value * 0.5, child: child),
        ),
      ),
      child: Icon(
        icon,
        key: ArenaReactionRain.riserKey,
        size: _size,
        color: tone,
        shadows: const [Shadow(color: Palette.navy0, blurRadius: 8)],
      ),
    );
  }
}

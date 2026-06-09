import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/blocks/create_game_form/shared.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// Live dual-thumb opponent-rating band, centred on the player's own rating.
/// The draft stores the spread as a negative `min` (below) and positive `max`
/// (above); this section translates between that and the slider's two offsets.
class OpponentRatingSection extends ConsumerWidget {
  const OpponentRatingSection({
    super.key,
    required this.game,
    required this.onGameUpdated,
  });

  final Game game;
  final void Function(Game) onGameUpdated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rating = ref.watch(currentUserProvider).value?.rating ?? 1263;
    final low = -(game.opponentRatingRangeMin ?? 0);
    final high = game.opponentRatingRangeMax ?? 0;

    return Column(
      crossAxisAlignment: .start,
      children: [
        FieldLabel(context.t.home.cg.opponentRating),
        _RatingRangeSlider(
          rating: rating,
          low: low,
          high: high,
          onChanged: (low, high) => onGameUpdated(
            game.copyWith(
              opponentRatingRangeMin: -low,
              opponentRatingRangeMax: high,
            ),
          ),
        ),
      ],
    );
  }
}

/// A live dual-thumb range centred on the player's rating. The left thumb sets
/// how far below (0…750), the right how far above. Drag (or tap) anywhere on the
/// track to move the nearest thumb; the fill spans the accepted band and the
/// ticks show the resulting opponent ratings.
class _RatingRangeSlider extends HookWidget {
  const _RatingRangeSlider({
    required this.rating,
    required this.low,
    required this.high,
    required this.onChanged,
  });

  final int rating;
  final int low;
  final int high;
  final void Function(int low, int high) onChanged;

  static const double _max = 750;
  // Keeps the knobs inside the box at the extremes.
  static const double _pad = 9;
  static const double _trackTop = 26;

  @override
  Widget build(BuildContext context) {
    // Which thumb the active drag controls; mutated without a rebuild.
    final dragLeft = useRef(true);

    return SizedBox(
      height: 56,
      child: LayoutBuilder(
        builder: (context, c) {
          final half = (c.maxWidth - _pad * 2) / 2;
          final centerX = _pad + half;
          final leftX = centerX - (low / _max) * half;
          final rightX = centerX + (high / _max) * half;

          int lowFromX(double x) =>
              ((centerX - x) / half * _max).clamp(0.0, _max).round();

          int highFromX(double x) =>
              ((x - centerX) / half * _max).clamp(0.0, _max).round();

          void onStart(DragStartDetails d) {
            final x = d.localPosition.dx;

            dragLeft.value = (x - leftX).abs() <= (x - rightX).abs();
          }

          void onUpdate(DragUpdateDetails d) {
            final x = d.localPosition.dx;

            if (dragLeft.value) {
              onChanged(lowFromX(x), high);
            } else {
              onChanged(low, highFromX(x));
            }
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: onStart,
            onHorizontalDragUpdate: onUpdate,
            child: MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // track
                  Positioned(
                    left: _pad,
                    right: _pad,
                    top: _trackTop,
                    child: Container(
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Palette.navy3,
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                    ),
                  ),
                  // accepted band
                  Positioned(
                    left: leftX,
                    width: rightX - leftX,
                    top: _trackTop,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: kPrimaryGradient,
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                      child: SizedBox(height: 8),
                    ),
                  ),
                  // dynamic ticks above each knob
                  _Tick(x: leftX, text: '${rating - low}'),
                  _Tick(x: centerX, text: '$rating'),
                  _Tick(x: rightX, text: '${rating + high}'),
                  // knobs: fixed "you" in the centre, draggable thumbs on the ends
                  _Knob(x: centerX, you: true),
                  _Knob(x: leftX),
                  _Knob(x: rightX),
                  // range extents
                  const Positioned(
                    left: 0,
                    bottom: 0,
                    child: Text(
                      '−750',
                      style: TextStyle(fontSize: 11, color: Palette.inkFaint),
                    ),
                  ),
                  const Positioned(
                    right: 0,
                    bottom: 0,
                    child: Text(
                      '+750',
                      style: TextStyle(fontSize: 11, color: Palette.inkFaint),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A rating label centred above the knob at horizontal offset [x].
class _Tick extends StatelessWidget {
  const _Tick({required this.x, required this.text});

  final double x;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: x - 30,
      width: 60,
      top: 0,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 11, color: Palette.inkDim),
      ),
    );
  }
}

/// A draggable thumb at horizontal offset [x]; the centre "you" knob is filled
/// in the primary colour.
class _Knob extends StatelessWidget {
  const _Knob({required this.x, this.you = false});

  // Knob centre aligns with the track centre.
  static const double _top = 22;

  final double x;
  final bool you;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: x - 8,
      top: _top,
      child: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: you ? Palette.yellow : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Palette.yellowDeep, width: 2),
        ),
      ),
    );
  }
}

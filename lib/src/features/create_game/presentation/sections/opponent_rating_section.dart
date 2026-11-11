import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/field_label.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// Live dual-thumb opponent-rating band, centred on the player's own rating.
/// The draft stores the spread as a negative `min` (below) and positive `max`
/// (above); this section translates between that and the slider's two offsets.
class OpponentRatingSection extends ConsumerWidget {
  const OpponentRatingSection({
    super.key,
    required this._game,
    required this._onGameUpdated,
  });

  final Game _game;
  final void Function(Game) _onGameUpdated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The platform's own starting rating (`User.rating` defaults to 1500 on the
    // backend), not the mockup's fixture player. `1263` was winged004's rating
    // in `design/home-form.jsx:224`, and centring a real band on it was a
    // number nobody's account had.
    final rating = ref.watch(currentUserProvider).value?.rating ?? 1500;
    final low = -(_game.opponentRatingRangeMin ?? 0);
    final high = _game.opponentRatingRangeMax ?? 0;

    return Column(
      crossAxisAlignment: .start,
      children: [
        FieldLabel(
          context.t.home.cg.opponentRating,
          info: context.t.home.cg.opponentRatingInfo,
        ),
        _RatingRangeSlider(
          rating: rating,
          low: low,
          high: high,
          onChanged: (low, high) => _onGameUpdated(
            _game.copyWith(
              opponentRatingRangeMin: -low,
              opponentRatingRangeMax: high,
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Said where the band is set, not only behind the info icon: the
        // server stores the band and holds nobody to it yet (EG-723).
        Text(
          context.t.home.cg.opponentRatingNote,
          style: AppText.captionFaint.copyWith(fontSize: 11.5, height: 1.45),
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
    required this._rating,
    required this._low,
    required this._high,
    required this._onChanged,
  });

  final int _rating;
  final int _low;
  final int _high;
  final void Function(int low, int high) _onChanged;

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
          final leftX = centerX - (_low / _max) * half;
          final rightX = centerX + (_high / _max) * half;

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
              _onChanged(lowFromX(x), _high);
            } else {
              _onChanged(_low, highFromX(x));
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
                        gradient: primaryGradient,
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                      child: SizedBox(height: 8),
                    ),
                  ),
                  // dynamic ticks above each knob
                  _Tick(x: leftX, text: '${_rating - _low}'),
                  _Tick(x: centerX, text: '$_rating'),
                  _Tick(x: rightX, text: '${_rating + _high}'),
                  // knobs: fixed "you" in the centre, draggable thumbs on the ends
                  _Knob(x: centerX, you: true),
                  _Knob(x: leftX),
                  _Knob(x: rightX),
                  // range extents
                  Positioned(
                    left: 0,
                    bottom: 0,
                    child: Text(
                      '−750',
                      style: AppText.captionFaint.copyWith(fontSize: 11),
                    ),
                  ),
                  // `design/home-form.jsx:227` puts the centre between the two
                  // extents, so the band reads as a span around a number rather
                  // than two unexplained limits.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Text(
                      context.t.home.cg.opponentRatingYou(rating: _rating),
                      textAlign: .center,
                      style: AppText.captionFaint.copyWith(fontSize: 11),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Text(
                      '+750',
                      style: AppText.captionFaint.copyWith(fontSize: 11),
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
  const _Tick({required this._x, required this._text});

  final double _x;
  final String _text;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: _x - 30,
      width: 60,
      top: 0,
      child: Text(
        _text,
        textAlign: TextAlign.center,
        style: AppText.caption.copyWith(fontSize: 11),
      ),
    );
  }
}

/// A draggable thumb at horizontal offset [x]; the centre "you" knob is filled
/// in the primary colour.
class _Knob extends StatelessWidget {
  const _Knob({required this._x, this._you = false});

  // Knob centre aligns with the track centre.
  static const double _top = 22;

  final double _x;
  final bool _you;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: _x - 8,
      top: _top,
      child: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: _you ? Palette.yellow : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Palette.yellowDeep, width: 2),
        ),
      ),
    );
  }
}

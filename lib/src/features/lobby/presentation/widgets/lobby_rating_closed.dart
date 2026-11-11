import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Which boards of the lobby are closed to the viewer by their rating, and
/// the range each of them takes (GR-PRES-19).
///
/// Handed down rather than threaded through every row: the board knows the
/// viewer and the games, the row three widgets below draws the action. A row
/// with nothing above it reads no label and offers Join, which is what a
/// preview of a row should do.
class LobbyRatingClosed extends InheritedWidget {
  const LobbyRatingClosed({
    super.key,
    required this.labels,
    required super.child,
  });

  /// Game id → the range that board takes, for the boards the viewer is
  /// outside of.
  final Map<String, String> labels;

  /// The range the board [gameId] takes when it is closed to the viewer.
  static String? labelOf(BuildContext context, String gameId) => context
      .dependOnInheritedWidgetOfExactType<LobbyRatingClosed>()
      ?.labels[gameId];

  @override
  bool updateShouldNotify(LobbyRatingClosed oldWidget) =>
      !_isSame(oldWidget.labels, labels);

  static bool _isSame(Map<String, String> a, Map<String, String> b) =>
      a.length == b.length &&
      a.entries.every((entry) => b[entry.key] == entry.value);
}

/// What a row offers in place of Join when the board does not take the
/// viewer's rating: the range it does take.
///
/// Not a disabled Join: a greyed button says "not now", and this is "not for
/// you" — with the reason, so nobody presses and is refused.
class RatingClosedPill extends StatelessWidget {
  const RatingClosedPill({super.key, required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: context.t.lobby.board.ratingClosedHint(range: _label),
      // Scaled to the action column it stands in for a button in: a range is
      // a little wider than "Join", and the column was sized for the button.
      child: FittedBox(
        fit: .scaleDown,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Palette.navy1,
            border: Border.all(color: Palette.line),
            borderRadius: AppRadii.brMd,
          ),
          child: Row(
            mainAxisSize: .min,
            spacing: 6,
            children: [
              const Icon(Icons.lock_outline, size: 13, color: Palette.inkFaint),
              Text(
                _label,
                style: AppText.captionStrong.copyWith(
                  color: Palette.inkDim,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

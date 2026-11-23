import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/analysis/domain/analysis_variation.dart';

export 'package:playchess2earn/src/features/analysis/domain/analysis_variation.dart';

/// Who came out on top — drives the result banner / score styling without the
/// analysis feature needing the game feature's `GameSide`.
enum AnalysisOutcome { whiteWon, blackWon, draw }

/// Everything the result panels need about a finished game, supplied by the
/// caller so the analysis feature stays independent of the game feature.
@immutable
class AnalysisResultInfo {
  const AnalysisResultInfo({
    required this.whiteNickname,
    required this.blackNickname,
    required this.whiteScore,
    required this.blackScore,
    required this.outcome,
    required this.headline,
    required this.endingText,
    this.white,
    this.black,
  });

  final String? whiteNickname;
  final String? blackNickname;

  /// Who sat each side, beyond the name — null when the caller has no one.
  final AnalysisPlayerInfo? white;
  final AnalysisPlayerInfo? black;

  /// Display labels for the centre score (e.g. `1`/`0`, or `½`/`½` for a draw).
  final String whiteScore;
  final String blackScore;
  final AnalysisOutcome outcome;

  /// Localized headline: the winner by name ("qwerty56 wins"), "Draw", or the
  /// winning colour when the seat has no name.
  final String headline;

  /// Localized description of how the game ended (checkmate, resignation, …).
  final String endingText;
}

/// One player on the result board: the picture and the rating, and what the
/// game did to it.
@immutable
class AnalysisPlayerInfo {
  const AnalysisPlayerInfo({this.avatarUrl, this.rating, this.ratingDelta});

  final String? avatarUrl;
  final int? rating;

  /// Null for a casual game, where nothing was rated — not the same as a
  /// rated game that moved the rating by nothing.
  final int? ratingDelta;
}

/// Board move-navigation, wired by the caller to its own history controller so
/// the graph / move list / pager can drive and reflect the board cursor.
@immutable
class AnalysisNavigation {
  const AnalysisNavigation({
    required this.currentPly,
    required this.onSeek,
    required this.onFirst,
    required this.onPrevious,
    required this.onNext,
    required this.onLast,
    this.variation,
    this.onExplore,
  });

  /// The ply currently shown on the board (1-based), or null at the start.
  final int? currentPly;

  /// The engine's line the board shows instead of the game, or null while it
  /// shows the game. The callbacks above all return the board to the game.
  final AnalysisVariation? variation;

  /// Puts an engine line on the board — null where the caller's board cannot
  /// show one, and the notes then stay plain text.
  final ValueChanged<AnalysisVariation>? onExplore;
  final ValueChanged<int> onSeek;
  final VoidCallback onFirst;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onLast;
}

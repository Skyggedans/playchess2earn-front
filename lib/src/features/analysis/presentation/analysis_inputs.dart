import 'package:flutter/foundation.dart';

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
  });

  final String? whiteNickname;
  final String? blackNickname;

  /// Display labels for the centre score (e.g. `1`/`0`, or `½`/`½` for a draw).
  final String whiteScore;
  final String blackScore;
  final AnalysisOutcome outcome;

  /// Localized "White/Black is victorious" / "Draw" line.
  final String headline;

  /// Localized description of how the game ended (checkmate, resignation, …).
  final String endingText;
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
  });

  /// The ply currently shown on the board (1-based), or null at the start.
  final int? currentPly;
  final ValueChanged<int> onSeek;
  final VoidCallback onFirst;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onLast;
}

import 'package:flutter/foundation.dart';

/// Generation state of the AI game-recap narrative: [pending] while the engine
/// analysis it builds on is still running, [ready] once [GameNarrative.text] is
/// available, [failed] if it can't be produced, or [locked] (EG-807) while the
/// viewer has not unlocked the round's AI analysis.
enum GameNarrativeStatus { pending, ready, failed, locked }

/// Why a [GameNarrativeStatus.locked] recap is locked: a guest has to
/// [signIn] first, a signed-in viewer to [unlock] the round for a credit, and
/// an earlier round of a series still being played waits until the series
/// ends ([gameNotFinished]) whoever asks.
enum GameNarrativeLockReason { signIn, unlock, gameNotFinished }

/// The AI-written recap of a finished game round.
@immutable
class GameNarrative {
  const GameNarrative({required this.status, this.text, this.reason});

  final GameNarrativeStatus status;
  final String? text;

  /// Set when [status] is [GameNarrativeStatus.locked].
  final GameNarrativeLockReason? reason;
}

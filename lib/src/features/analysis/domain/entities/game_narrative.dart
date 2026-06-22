import 'package:flutter/foundation.dart';

/// Generation state of the AI game-recap narrative: [pending] while the engine
/// analysis it builds on is still running, [ready] once [GameNarrative.text] is
/// available, or [failed] if it can't be produced.
enum GameNarrativeStatus { pending, ready, failed }

/// The AI-written recap of a finished game round.
@immutable
class GameNarrative {
  const GameNarrative({required this.status, this.text});

  final GameNarrativeStatus status;
  final String? text;
}

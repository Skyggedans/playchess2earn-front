import 'package:playchess2earn/src/features/analysis/data/models/game_narrative_model.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';

/// Maps the wire model to the domain entity. The server's `status` is a loose
/// string; unknown values degrade to [GameNarrativeStatus.failed].
GameNarrative gameNarrativeModelToGameNarrative(GameNarrativeModel model) {
  return GameNarrative(
    status: _statusFromString(model.status),
    text: model.text,
  );
}

GameNarrativeStatus _statusFromString(String status) => switch (status) {
  'PENDING' => .pending,
  'READY' => .ready,
  _ => .failed,
};

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/analysis/data/mappers/game_narrative_mapper.dart';
import 'package:playchess2earn/src/features/analysis/data/models/game_narrative_model.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';

GameNarrative _read(Map<String, dynamic> json) =>
    gameNarrativeModelToGameNarrative(GameNarrativeModel.fromJson(json));

void main() {
  test('a recap the viewer has not unlocked reads locked, and says whether '
      'signing in or unlocking is the way to it', () {
    final guest = _read(const {'status': 'LOCKED', 'reason': 'SIGN_IN'});
    final viewer = _read(const {'status': 'LOCKED', 'reason': 'UNLOCK'});

    expect(guest.status, GameNarrativeStatus.locked);
    expect(guest.reason, GameNarrativeLockReason.signIn);
    expect(guest.text, isNull);
    expect(viewer.reason, GameNarrativeLockReason.unlock);
  });

  test('a written recap reads ready with no lock', () {
    final ready = _read(const {'status': 'READY', 'text': 'A sharp game.'});

    expect(ready.status, GameNarrativeStatus.ready);
    expect(ready.text, 'A sharp game.');
    expect(ready.reason, isNull);
  });

  test('a status or a reason this build does not know does not throw', () {
    final unknown = _read(const {'status': 'SOMETHING_NEW', 'reason': 'WHY'});

    expect(unknown.status, GameNarrativeStatus.failed);
    expect(unknown.reason, isNull);
  });
}

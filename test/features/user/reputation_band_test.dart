import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';

// ReputationBand mirrors the backend enum of the same name. These boundaries are
// the contract between them: the client re-derives a band from a bare score in
// ReputationChip, and a silent drift there would label players wrongly. The
// backend's ReputationBandTest pins the same ten points.
void main() {
  test('of maps scores to bands inclusive of the floor', () {
    expect(ReputationBand.of(100), ReputationBand.excellent);
    expect(ReputationBand.of(90), ReputationBand.excellent);
    expect(ReputationBand.of(89), ReputationBand.good);
    expect(ReputationBand.of(70), ReputationBand.good);
    expect(ReputationBand.of(69), ReputationBand.warning);
    expect(ReputationBand.of(50), ReputationBand.warning);
    expect(ReputationBand.of(49), ReputationBand.restricted);
    expect(ReputationBand.of(30), ReputationBand.restricted);
    expect(ReputationBand.of(29), ReputationBand.suspended);
    expect(ReputationBand.of(0), ReputationBand.suspended);
  });

  test('the floors mirror the backend ReputationBand table', () {
    expect(ReputationBand.values.map((band) => band.min).toList(), [
      90,
      70,
      50,
      30,
      0,
    ]);
  });

  // A first ENGINE_ASSISTANCE verdict takes the starting 80 down to 40 —
  // RESTRICTED, not SUSPENDED. The band cannot express a lock, which is why a
  // lock is its own sanction rather than a derivation from the score.
  test(
    'the harshest single verdict from the starting score lands on restricted',
    () {
      expect(ReputationBand.of(80 - 40), ReputationBand.restricted);
    },
  );
}

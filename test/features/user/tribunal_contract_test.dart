import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/data/mappers/tribunal_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/tribunal.dart';

/// A real `GET /tribunal/moderator/me`, captured verbatim from the running
/// backend on 2026-08-24 rather than written by hand.
///
/// The absences are the contract: Jackson omits every null, so an account that
/// has never sat the calibration carries no `calibration` key at all, and a
/// bond that was never posted carries no `state`, `postedAt` or `settledAt`.
/// A hand-written fixture would have filled all of them in.
const _neverSat =
    '{"isModerator":false,'
    '"eligibility":{"reputationHave":80,"reputationNeed":90,"gamesHave":0,"gamesNeed":500,'
    '"accountAgeMonthsHave":0,"accountAgeMonthsNeed":6,"calibrationPassed":false,'
    '"calibrationPassMark":6,"calibrationQuestions":8,"bondHeldUsd":0,"bondRequiredUsd":20.00,'
    '"meetsBaseline":false,"meetsAll":false},'
    '"bond":{"requiredUsd":20.00,"heldUsd":0,"returnAccuracyPct":70}}';

void main() {
  test('a candidate who has done nothing yet decodes without a hole in it', () {
    final json = jsonDecode(_neverSat) as Map<String, dynamic>;

    expect(json.containsKey('calibration'), isFalse);
    expect((json['bond'] as Map).containsKey('state'), isFalse);

    final status = tribunalModeratorStatusModelToEntity(
      TribunalModeratorStatusModel.fromJson(json),
    );

    expect(status.isModerator, isFalse);
    expect(status.calibration, isNull);
    expect(status.bond?.state, isNull);
    expect(status.bond?.requiredUsd, 20);
    expect(status.bond?.returnAccuracyPct, 70);
  });

  test('the published figures ride the wire rather than the copy', () {
    // $20 and 70% are what the client already promises in writing; carrying
    // them means config and sentence cannot drift apart.
    final status = tribunalModeratorStatusModelToEntity(
      TribunalModeratorStatusModel.fromJson(
        jsonDecode(_neverSat) as Map<String, dynamic>,
      ),
    );

    expect(status.eligibility.bondRequiredUsd, 20);
    expect(status.eligibility.calibrationQuestions, 8);
    expect(status.eligibility.calibrationPassMark, 6);
  });

  // Load-bearing: the client enables the button that STARTS the calibration and
  // the bond on the baseline. If it ever came back false for an otherwise
  // qualified candidate, the whole path would deadlock.
  test('the baseline and the whole are shipped separately', () {
    final status = tribunalModeratorStatusModelToEntity(
      TribunalModeratorStatusModel.fromJson(
        jsonDecode(_neverSat) as Map<String, dynamic>,
      ),
    );

    expect(status.eligibility.meetsBaseline, isFalse);
    expect(status.eligibility.meetsAll, isFalse);
  });
}

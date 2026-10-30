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

/// `GET /tribunal/moderator/me` for a reviewer who is already a moderator,
/// written to the contract the backend's V150 ships (EG-667) while the stand is
/// rebuilt — replace it with a capture once it runs.
const _sittingModerator =
    '{"isModerator":true,"accuracyPct":94,"reviewedCount":117,'
    '"earningsThisMonthUsd":18.50,'
    '"eligibility":{"reputationHave":95,"reputationNeed":90,"gamesHave":4101,"gamesNeed":500,'
    '"accountAgeMonthsHave":60,"accountAgeMonthsNeed":6,"calibrationPassed":true,'
    '"calibrationScore":7,"calibrationPassMark":6,"calibrationQuestions":8,'
    '"bondHeldUsd":20.00,"bondRequiredUsd":20.00,"meetsBaseline":true,"meetsAll":true},'
    '"bond":{"requiredUsd":20.00,"heldUsd":20.00,"state":"HELD",'
    '"postedAt":1781190000000,"returnAccuracyPct":70}}';

/// An archive row for a verdict the accused won on appeal, as the backend
/// shapes it from 2026-10-14 (EG-576, EG-578): the case's game from the
/// accused's side, and the overturn the server always sent and the client
/// dropped. Written to the agreed contract while the backend half is built —
/// replace it with a capture once it runs. Jackson omits nulls, so the case's
/// own `appealOfCaseId` is absent rather than null.
const _overturnedRow =
    '{"id":1531,"type":"ENGINE_ASSISTANCE","title":"Engine assistance",'
    '"accused":"winged004","resolvedAt":1781296800000,"verdict":"GUILTY",'
    '"penaltySummary":"−40 reputation","gameId":"g-4087","agree":4,"total":5,'
    '"panel":[],"overturnedAt":1781553120000,"overturnedByCaseId":1600,'
    '"timedOut":false,'
    '"game":{"gameId":"g-4087","roundNumber":1,"opponentNickname":"frosted_bishop",'
    '"timeBase":300000,"timeIncrement":0,"stake":10.00,"playedAt":1781190000000}}';

/// `GET /tribunal/cases/{id}/appeal` for an appeal that won, to the same
/// contract (EG-577, EG-578): the statement goes back only to the accused, the
/// amount is a BigDecimal and the return an epoch.
const _wonAppeal =
    '{"originalCaseId":1531,"canAppeal":false,"blockedBy":"ALREADY_APPEALED",'
    '"minStatementChars":40,"appealCaseId":1600,"appealStatus":"RESOLVED",'
    '"appealFiledAt":1781359320000,"appealVotesIn":5,"appealVotesNeeded":5,'
    '"appealOutcome":"NOT_GUILTY","overturnedAt":1781553120000,'
    '"statement":"These were my King’s Gambit prep lines.",'
    '"clawedBackAmount":17.00,"clawbackReturnedAt":1781553120000}';

void main() {
  test('an overturned verdict decodes with its game and its appeal', () {
    final resolved = tribunalResolvedCaseModelToEntity(
      TribunalResolvedCaseModel.fromJson(
        jsonDecode(_overturnedRow) as Map<String, dynamic>,
      ),
    );

    expect(resolved.overturnedByCaseId, 1600);
    expect(resolved.overturnedAt, isNotNull);
    expect(resolved.appealOfCaseId, isNull);
    expect(resolved.game?.opponentNickname, 'frosted_bishop');
    expect(resolved.game?.stake, 10);
  });

  test('a won appeal decodes its statement and the money it gave back', () {
    final state = appealStateModelToEntity(
      AppealStateModel.fromJson(jsonDecode(_wonAppeal) as Map<String, dynamic>),
    );

    expect(state.isUpheld, isTrue);
    expect(state.statement, 'These were my King’s Gambit prep lines.');
    expect(state.clawedBack, 17);
    expect(state.clawbackReturnedAt, isNotNull);
  });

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

    // A candidate is told nothing about moderator earnings: the key is absent
    // for them, which is the difference between "not a moderator" and "a
    // moderator who earned nothing" (EG-667).
    expect(json.containsKey('earningsThisMonthUsd'), isFalse);
    expect(status.earningsThisMonthUsd, isNull);
  });

  /// A sitting moderator, to the contract the backend's V150 ships (EG-667):
  /// the month's fine-pool earnings are a BigDecimal, serialised with their
  /// cents like every other money field on this endpoint.
  test('a sitting moderator is told what the fine pool paid them', () {
    final status = tribunalModeratorStatusModelToEntity(
      TribunalModeratorStatusModel.fromJson(
        jsonDecode(_sittingModerator) as Map<String, dynamic>,
      ),
    );

    expect(status.isModerator, isTrue);
    expect(status.accuracyPct, 94);
    expect(status.reviewedCount, 117);
    expect(status.earningsThisMonthUsd, 18.50);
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

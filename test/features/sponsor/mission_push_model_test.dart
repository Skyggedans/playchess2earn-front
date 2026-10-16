import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';

/// The frame on `/topic/user/{id}/missions`, as the server writes it: null
/// fields are omitted, not sent as null.
void main() {
  test('a PAID frame carries the recipient\'s own claim', () {
    final push = MissionPushModel.fromJson({
      'kind': 'PAID',
      'missionId': 10,
      'claim': {
        'claimId': 5,
        'missionId': 10,
        'template': 'FINISH_EVENT',
        'state': 'PAID',
        'rewardAmount': 2,
      },
      'fundLeft': 246,
      'fundTotal': 400,
      'exhausted': false,
      'ended': false,
    });

    expect(push.kind, SponsorModelMissionPushKind.PAID);
    expect(push.missionId, 10);
    expect(push.claim?.claimId, 5);
    expect(push.claim?.state, SponsorModelClaimState.PAID);
    expect(push.fundLeft, 246);
    expect(push.fundTotal, 400);
  });

  test('a FUND frame has no claim, and absent flags read as false', () {
    final push = MissionPushModel.fromJson({
      'kind': 'FUND',
      'missionId': 10,
      'fundLeft': 100,
      'fundTotal': 400,
    });

    expect(push.kind, SponsorModelMissionPushKind.FUND);
    expect(push.claim, isNull);
    expect(push.exhausted, isFalse);
    expect(push.ended, isFalse);
  });

  test('an ended FUND frame says so', () {
    final push = MissionPushModel.fromJson({
      'kind': 'FUND',
      'missionId': 10,
      'fundLeft': 0,
      'fundTotal': 400,
      'exhausted': false,
      'ended': true,
    });

    expect(push.ended, isTrue);
  });

  test('a kind this build predates reads as unknown, not as an error', () {
    final push = MissionPushModel.fromJson({
      'kind': 'SOMETHING_NEW',
      'missionId': 10,
      'fundLeft': 0,
      'fundTotal': 0,
    });

    expect(push.kind, SponsorModelMissionPushKind.UNKNOWN);
  });
}

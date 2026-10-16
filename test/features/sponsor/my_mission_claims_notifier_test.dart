import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

import 'sponsor_fakes.dart';

const _me = User(id: 7, nickname: 'alex');

const _topic = '/topic/user/7/missions';

/// A REST read that answers when the test says so, to put a push inside the
/// window between the request and its reply.
class _SlowRepository extends FakeSponsorRepository {
  final Completer<void> gate = Completer<void>();

  @override
  Future<List<MissionClaim>> myClaims() async {
    await gate.future;

    return super.myClaims();
  }
}

MissionClaim _claim(
  int claimId,
  int missionId, {
  MissionClaimState state = .active,
  int progress = 0,
  double fundLeft = 100,
  double fundTotal = 400,
}) => MissionClaim(
  claimId: claimId,
  missionId: missionId,
  template: .playGames,
  state: state,
  progress: progress,
  threshold: 3,
  rewardAmount: 2,
  fundLeft: fundLeft,
  fundTotal: fundTotal,
);

Map<String, dynamic> _claimJson(
  int claimId,
  int missionId,
  String state,
  int progress,
) => {
  'claimId': claimId,
  'missionId': missionId,
  'template': 'PLAY_GAMES',
  'state': state,
  'progress': progress,
  'threshold': 3,
  'rewardAmount': 2,
  'fundLeft': 100,
  'fundTotal': 400,
};

void main() {
  late ProviderContainer container;
  late FakeSponsorRepository repository;

  Future<void> start(FakeSponsorRepository fake) async {
    repository = fake;
    container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _me),
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        authorizedChanneledStompClientProvider.overrideWith((ref) {
          final client = ChanneledStompClient(
            'ws://localhost/test',
            startConnected: false,
          );

          ref.onDispose(client.dispose);

          return client;
        }),
      ],
    );
    addTearDown(container.dispose);
  }

  void push(Map<String, dynamic> frame) {
    container
        .read(authorizedStompChannelProvider(_topic))
        .onRxData(StompFrame(command: 'MESSAGE', body: jsonEncode(frame)));
  }

  Future<List<MissionClaim>> claims() async {
    await pumpEventQueue();

    return container.read(myMissionClaimsProvider).requireValue;
  }

  Future<void> open() async {
    container.listen(myMissionClaimsProvider, (_, _) {});
    await container.read(myMissionClaimsProvider.future);
    await pumpEventQueue();
  }

  test('a PROGRESS push updates the row it names', () async {
    await start(FakeSponsorRepository()..nextClaims = [_claim(1, 10)]);
    await open();

    push({
      'kind': 'PROGRESS',
      'missionId': 10,
      'claim': _claimJson(1, 10, 'ACTIVE', 2),
      'fundLeft': 100,
      'fundTotal': 400,
    });

    final rows = await claims();

    expect(rows, hasLength(1));
    expect(rows.single.progress, 2);
  });

  test('a push for a claim not held yet adds a row', () async {
    await start(FakeSponsorRepository()..nextClaims = [_claim(1, 10)]);
    await open();

    push({
      'kind': 'CLAIMABLE',
      'missionId': 11,
      'claim': _claimJson(2, 11, 'CLAIMABLE', 3),
      'fundLeft': 100,
      'fundTotal': 400,
    });

    final rows = await claims();

    expect(rows.map((row) => row.claimId), [1, 2]);
    expect(rows.last.state, MissionClaimState.claimable);
  });

  test('a PAID push keeps the row, as paid', () async {
    await start(
      FakeSponsorRepository()
        ..nextClaims = [_claim(1, 10, state: .claimable, progress: 3)],
    );
    await open();

    push({
      'kind': 'PAID',
      'missionId': 10,
      'claim': _claimJson(1, 10, 'PAID', 3),
      'fundLeft': 98,
      'fundTotal': 400,
    });

    final rows = await claims();

    expect(rows.single.state, MissionClaimState.paid);
  });

  test('a FUND push updates every row of the mission, and no other', () async {
    await start(
      FakeSponsorRepository()
        ..nextClaims = [_claim(1, 10), _claim(2, 10), _claim(3, 11)],
    );
    await open();

    push({
      'kind': 'FUND',
      'missionId': 10,
      'fundLeft': 0,
      'fundTotal': 400,
      'exhausted': true,
    });

    final rows = await claims();

    expect(rows.where((row) => row.missionId == 10).map((r) => r.fundLeft), [
      0,
      0,
    ]);
    expect(
      rows.where((row) => row.missionId == 10).every((r) => r.isExhausted),
      isTrue,
    );
    expect(rows.last.fundLeft, 100);
    expect(rows.last.isExhausted, isFalse);
  });

  test('an ended FUND push drops the mission\'s unpaid rows only', () async {
    await start(
      FakeSponsorRepository()
        ..nextClaims = [
          _claim(1, 10),
          _claim(2, 10, state: .claimable),
          _claim(3, 10, state: .paid),
          _claim(4, 11),
        ],
    );
    await open();

    push({
      'kind': 'FUND',
      'missionId': 10,
      'fundLeft': 0,
      'fundTotal': 400,
      'ended': true,
    });

    final rows = await claims();

    expect(rows.map((row) => row.claimId), [3, 4]);
  });

  test('a frame of a kind this build predates changes nothing', () async {
    await start(FakeSponsorRepository()..nextClaims = [_claim(1, 10)]);
    await open();

    push({
      'kind': 'SOMETHING_NEW',
      'missionId': 10,
      'fundLeft': 0,
      'fundTotal': 0,
    });

    final rows = await claims();

    expect(rows.single.progress, 0);
    expect(rows.single.fundLeft, 100);
  });

  test(
    'a rebuilt stream does not re-apply the last push over a paid row',
    () async {
      await start(FakeSponsorRepository()..nextClaims = [_claim(1, 10)]);
      await open();

      push({
        'kind': 'CLAIMABLE',
        'missionId': 10,
        'claim': _claimJson(1, 10, 'CLAIMABLE', 3),
        'fundLeft': 100,
        'fundTotal': 400,
      });
      await pumpEventQueue();

      container
          .read(myMissionClaimsProvider.notifier)
          .collected(_claim(1, 10, state: .paid, progress: 3));

      // A token refresh rebuilds the socket client and so the push stream, which
      // then still holds the last frame as its previous value.
      container.invalidate(authorizedChanneledStompClientProvider);
      await pumpEventQueue();

      final rows = await claims();

      expect(rows.single.state, MissionClaimState.paid);
    },
  );

  test('a stream error does not re-apply the last push', () async {
    await start(FakeSponsorRepository()..nextClaims = [_claim(1, 10)]);
    await open();

    push({
      'kind': 'CLAIMABLE',
      'missionId': 10,
      'claim': _claimJson(1, 10, 'CLAIMABLE', 3),
      'fundLeft': 100,
      'fundTotal': 400,
    });
    await pumpEventQueue();

    container
        .read(myMissionClaimsProvider.notifier)
        .collected(_claim(1, 10, state: .paid, progress: 3));

    container
        .read(authorizedStompChannelProvider(_topic))
        .onRxError(StompFrame(command: 'ERROR', body: '{}'));
    await pumpEventQueue();

    final rows = await claims();

    expect(rows.single.state, MissionClaimState.paid);
  });

  test('a push that lands before the REST read is not lost', () async {
    final slow = _SlowRepository()..nextClaims = [_claim(1, 10)];

    await start(slow);
    container.listen(myMissionClaimsProvider, (_, _) {});
    await pumpEventQueue();

    push({
      'kind': 'PROGRESS',
      'missionId': 10,
      'claim': _claimJson(1, 10, 'ACTIVE', 2),
      'fundLeft': 100,
      'fundTotal': 400,
    });
    await pumpEventQueue();

    slow.gate.complete();
    await container.read(myMissionClaimsProvider.future);

    final rows = await claims();

    expect(rows.single.progress, 2);
  });
}

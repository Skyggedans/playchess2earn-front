import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_beacon.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/record_sponsor_beacons_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/integration/sponsor_beacon_adapter.dart';
import 'package:playchess2earn/src/features/sponsor/integration/widgets.dart';

import 'sponsor_fakes.dart';

/// Answers every request with 204, and remembers each one.
class _RecordingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    return ResponseBody.fromString('', 204);
  }

  @override
  void close({bool force = false}) {}
}

const _heroImpression = SponsorBeaconEvent(
  brand: 'nordwing',
  placement: .tournamentHero,
  kind: .impression,
);

/// The sponsor beacon (EG-785): impressions and clicks of brand placements,
/// batched, deduplicated and fire-and-forget.
///
/// Driven inside `testWidgets` for its fake clock and timers: the batch leaves
/// on a timer and the repeat filter reads `clock`.
void main() {
  group('the beacon', () {
    late List<List<SponsorBeaconEvent>> sent;
    late SponsorBeacon beacon;

    setUp(() {
      sent = [];
      beacon = SponsorBeacon(send: (events) async => sent.add(events));
    });

    tearDown(() => beacon.dispose());

    testWidgets('one batch leaves a moment after the first event', (
      tester,
    ) async {
      beacon
        ..impression('nordwing', .tournamentHero)
        ..impression('nordwing', .lobbyRow)
        ..click('halvard', .winnerBadge);

      expect(sent, isEmpty);

      await tester.pump(beacon.flushDelay);

      expect(sent, hasLength(1));
      expect(sent.single, [
        _heroImpression,
        const SponsorBeaconEvent(
          brand: 'nordwing',
          placement: .lobbyRow,
          kind: .impression,
        ),
        const SponsorBeaconEvent(
          brand: 'halvard',
          placement: .winnerBadge,
          kind: .click,
        ),
      ]);
    });

    testWidgets('the same impression twice is sent once', (tester) async {
      beacon
        ..impression('nordwing', .tournamentHero)
        ..impression('nordwing', .tournamentHero);
      await tester.pump(beacon.flushDelay);

      // A remount after the batch left is still the same view.
      beacon.impression('nordwing', .tournamentHero);
      await tester.pump(beacon.flushDelay);

      expect(sent, [
        [_heroImpression],
      ]);
    });

    testWidgets('an impression and a click of one placement are two', (
      tester,
    ) async {
      beacon
        ..impression('nordwing', .tournamentHero)
        ..click('nordwing', .tournamentHero);
      await tester.pump(beacon.flushDelay);

      expect(sent.single, hasLength(2));
    });

    testWidgets('after the repeat window the same impression counts again', (
      tester,
    ) async {
      beacon.impression('nordwing', .tournamentHero);
      await tester.pump(beacon.flushDelay);
      await tester.pump(beacon.repeatWindow);

      beacon.impression('nordwing', .tournamentHero);
      await tester.pump(beacon.flushDelay);

      expect(sent, [
        [_heroImpression],
        [_heroImpression],
      ]);
    });

    testWidgets('a full batch leaves at once', (tester) async {
      for (final i in Iterable<int>.generate(SponsorBeacon.maxBatch)) {
        beacon.impression('brand-$i', .lobbyRow);
      }

      expect(sent.single, hasLength(SponsorBeacon.maxBatch));

      await tester.pump(beacon.flushDelay);

      expect(sent, hasLength(1));
    });

    testWidgets('a disposed beacon sends nothing it had queued', (
      tester,
    ) async {
      beacon
        ..impression('nordwing', .tournamentHero)
        ..dispose();
      await tester.pump(beacon.flushDelay);

      expect(sent, isEmpty);
    });
  });

  group('the use case', () {
    test('a batch the server refuses never reaches the screen', () async {
      final repository = FakeSponsorRepository()
        ..failWith = DioException.connectionError(
          requestOptions: RequestOptions(),
          reason: 'offline',
        );

      await expectLater(
        RecordSponsorBeaconsUseCase(repository: repository)([_heroImpression]),
        completes,
      );
      expect(repository.beaconBatches, [
        [_heroImpression],
      ]);
    });

    test('an empty batch is not sent at all', () async {
      final repository = FakeSponsorRepository();

      await RecordSponsorBeaconsUseCase(repository: repository)(const []);

      expect(repository.beaconBatches, isEmpty);
    });
  });

  group('the wire', () {
    test(
      'a batch is one POST to /sponsors/beacon with the wire words',
      () async {
        final adapter = _RecordingAdapter();
        final dio = Dio()..httpClientAdapter = adapter;

        final repository = SponsorRepositoryImpl(
          api: SponsorApi(dio, baseUrl: 'https://api.example.com'),
          brandApi: BrandApi(dio, baseUrl: 'https://api.example.com'),
          missionApi: MissionApi(dio, baseUrl: 'https://api.example.com'),
        );

        await repository.recordBeacons(const [
          _heroImpression,
          SponsorBeaconEvent(
            brand: 'nordwing',
            placement: .sponsorPage,
            kind: .click,
          ),
        ]);

        final request = adapter.requests.single;

        expect(request.method, 'POST');
        expect(request.uri.path, '/sponsors/beacon');
        expect(jsonDecode(jsonEncode(request.data)), {
          'events': [
            {
              'brand': 'nordwing',
              'placement': 'tournamentHero',
              'kind': 'impression',
            },
            {'brand': 'nordwing', 'placement': 'sponsorPage', 'kind': 'click'},
          ],
        });
      },
    );
  });

  group('a placement', () {
    testWidgets('reports one impression however often it rebuilds', (
      tester,
    ) async {
      final repository = FakeSponsorRepository();
      final rebuild = ValueNotifier(0);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sponsorRepositoryProvider.overrideWithValue(repository)],
          child: Directionality(
            textDirection: .ltr,
            child: ValueListenableBuilder<int>(
              valueListenable: rebuild,
              builder: (context, value, _) => SponsorImpression(
                brand: 'nordwing',
                placement: .tournamentHero,
                child: Text('$value'),
              ),
            ),
          ),
        ),
      );

      rebuild.value++;
      await tester.pump();
      rebuild.value++;
      await tester.pump(const Duration(seconds: 2));

      expect(repository.beaconBatches, [
        [_heroImpression],
      ]);
    });

    testWidgets('a followed placement reports a click', (tester) async {
      final repository = FakeSponsorRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sponsorRepositoryProvider.overrideWithValue(repository)],
          child: Directionality(
            textDirection: .ltr,
            child: Builder(
              builder: (context) => GestureDetector(
                onTap: () =>
                    reportSponsorClick(context, 'nordwing', .winnerBadge),
                child: const Text('badge'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('badge'));
      await tester.pump(const Duration(seconds: 2));

      expect(repository.beaconBatches, [
        [
          const SponsorBeaconEvent(
            brand: 'nordwing',
            placement: .winnerBadge,
            kind: .click,
          ),
        ],
      ]);
    });
  });
}

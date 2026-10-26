import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// Campaign events on the wire. The server leaves null fields out and refuses a
/// property it does not know, so the attach body is exactly `tournamentIds`.
void main() {
  late _Wire wire;
  late SponsorRepositoryImpl repository;

  setUp(() {
    wire = _Wire();

    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = wire;

    repository = SponsorRepositoryImpl(
      api: SponsorApi(dio, baseUrl: 'http://test'),
      brandApi: BrandApi(dio, baseUrl: 'http://test'),
      missionApi: MissionApi(dio, baseUrl: 'http://test'),
    );
  });

  test('available events ask for the campaign and read the reasons', () async {
    wire.answer = jsonEncode([
      {
        'tournament': {
          'id': 'aaa111',
          'name': 'Friday Blitz',
          'slug': 'fb',
          'speed': 'BLITZ',
          'startsAt': 1920000000000,
          'eventClass': 'YOUTH',
        },
        'blockedReason': 'YOUTH_MONEY_MISSION',
      },
      {
        'tournament': {
          'id': 'bbb222',
          'name': 'Open',
          'slug': 'op',
          'speed': 'BLITZ',
          'startsAt': 1920000000000,
        },
      },
      {
        'tournament': {
          'id': 'ccc333',
          'name': 'Odd',
          'slug': 'od',
          'speed': 'BLITZ',
          'startsAt': 1920000000000,
        },
        'blockedReason': 'SOMETHING_NEW',
      },
      {
        'tournament': {
          'id': 'ddd444',
          'name': 'Late',
          'slug': 'la',
          'speed': 'BLITZ',
          'startsAt': 1920000000000,
        },
        'blockedReason': 'EVENT_AFTER_TERM',
      },
    ]);

    final rows = await repository.availableEvents('nordwing', 7);

    expect(wire.calls.single, 'GET /brands/nordwing/events/available');
    expect(wire.queries.single, {'campaignId': 7});
    expect(rows[0].tournament.name, 'Friday Blitz');
    expect(rows[0].blockedReason, SponsorEventBlockedReason.youthMoneyMission);
    expect(rows[1].blockedReason, isNull);
    expect(rows[2].blockedReason, SponsorEventBlockedReason.unknown);
    expect(rows[3].blockedReason, SponsorEventBlockedReason.eventAfterTerm);
  });

  test('attach posts only the ids and answers the campaign', () async {
    wire.answer = jsonEncode({
      'id': 7,
      'name': 'Spring',
      'status': 'DRAFT',
      'events': [
        {'tournamentId': 'aaa111'},
      ],
    });

    final campaign = await repository.attachEvents('nordwing', 7, [
      'aaa111',
      'bbb222',
    ]);

    expect(wire.calls.single, 'POST /brands/nordwing/campaigns/7/events');
    expect(wire.bodies.single, {
      'tournamentIds': ['aaa111', 'bbb222'],
    });
    expect(campaign.events.single.tournamentId, 'aaa111');
  });

  test('detach deletes one event and answers the campaign', () async {
    wire.answer = jsonEncode({'id': 7, 'name': 'Spring', 'status': 'DRAFT'});

    final campaign = await repository.detachEvent('nordwing', 7, 'aaa111');

    expect(
      wire.calls.single,
      'DELETE /brands/nordwing/campaigns/7/events/aaa111',
    );
    expect(campaign.events, isEmpty);
  });
}

class _Wire implements HttpClientAdapter {
  final List<String> calls = [];
  final List<Object?> bodies = [];
  final List<Map<String, dynamic>> queries = [];

  String answer = '{}';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${options.method} ${options.path}');
    bodies.add(options.data);
    queries.add(options.queryParameters);

    return ResponseBody.fromString(
      answer,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

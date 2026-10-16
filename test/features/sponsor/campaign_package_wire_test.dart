import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';

/// The package on the wire. The server's mapper fails on a property it does not
/// know, so the update body must not carry the package at all, and it leaves
/// null fields out of what it sends back.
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

  test('a create carries the package id', () async {
    wire.answer = jsonEncode({
      'id': 1,
      'name': 'Autumn',
      'status': 'DRAFT',
      'packageId': 'series',
    });

    final created = await repository.createCampaign(
      'nordwing',
      name: 'Autumn',
      prizeBoostBudget: 2000,
      missionBudget: 600,
      packageId: 'series',
    );

    expect(wire.calls.single, 'POST /brands/nordwing/campaigns');
    expect(wire.bodies.single, {
      'name': 'Autumn',
      'prizeBoostBudget': 2000,
      'missionBudget': 600,
      'packageId': 'series',
    });
    expect(created.packageId, 'series');
  });

  test('a create without a package leaves the property out', () async {
    wire.answer = jsonEncode({'id': 1, 'name': 'Autumn', 'status': 'DRAFT'});

    await repository.createCampaign(
      'nordwing',
      name: 'Autumn',
      prizeBoostBudget: 2000,
    );

    expect((wire.bodies.single as Map).containsKey('packageId'), isFalse);
  });

  test('an update never names a package', () async {
    wire.answer = jsonEncode({
      'id': 7,
      'name': 'Autumn',
      'status': 'DRAFT',
      'packageId': 'series',
    });

    await repository.updateCampaign(
      'nordwing',
      7,
      name: 'Autumn',
      prizeBoostBudget: 2000,
      missionBudget: 600,
    );

    expect(wire.calls.single, 'PUT /brands/nordwing/campaigns/7');
    expect((wire.bodies.single as Map).containsKey('packageId'), isFalse);
  });

  test(
    'a campaign reads its package, end and event gate; absent is null',
    () async {
      wire.answer = jsonEncode({
        'id': 7,
        'name': 'Autumn',
        'status': 'LIVE',
        'packageId': 'series',
        'endsAt': 1920000000000,
        'takesEvents': true,
      });

      final live = await repository.campaign('nordwing', 7);

      expect(live.packageId, 'series');
      expect(live.endsAt, DateTime.fromMillisecondsSinceEpoch(1920000000000));
      expect(live.takesEvents, isTrue);

      wire.answer = jsonEncode({'id': 8, 'name': 'Old', 'status': 'DRAFT'});

      final plain = await repository.campaign('nordwing', 8);

      expect(plain.packageId, isNull);
      expect(plain.endsAt, isNull);
      expect(plain.takesEvents, isFalse);
    },
  );

  test('a package reads its floor and term; absent is null', () async {
    wire.answer = jsonEncode([
      {
        'id': 'series',
        'name': 'Series Partner',
        'selfServe': true,
        'minBudget': 2500,
        'periodDays': 30,
      },
      {'id': 'title', 'name': 'Title Partner'},
    ]);

    final packages = await repository.packages();

    expect(packages.first.minBudget, 2500);
    expect(packages.first.periodDays, 30);
    expect(packages.last.minBudget, isNull);
    expect(packages.last.periodDays, isNull);
  });
}

class _Wire implements HttpClientAdapter {
  final List<String> calls = [];
  final List<Object?> bodies = [];

  String answer = '{}';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${options.method} ${options.path}');
    bodies.add(options.data);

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

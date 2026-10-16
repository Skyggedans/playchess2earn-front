import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// Media consents on the wire. The server leaves null fields out and refuses a
/// property it does not know, so the grant body is exactly `campaignId` and
/// `purpose`.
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

  test('offers ask for the tournament and read both purposes', () async {
    wire.answer = jsonEncode([
      {
        'campaignId': 7,
        'sponsorSlug': 'nordwing',
        'sponsorName': 'Nordwing',
        'tournamentId': 'aaa111',
        'place': 2,
        'purpose': 'WINNER_BADGE',
        'shares': 'nickname,avatar,placing',
        'text': 'You agree …',
        'textVersion': '2026-10-17',
        'granted': true,
        'consentId': 31,
        'grantedAt': 1920000000000,
      },
      {
        'campaignId': 7,
        'sponsorSlug': 'nordwing',
        'sponsorName': 'Nordwing',
        'tournamentId': 'aaa111',
        'place': 2,
        'purpose': 'NAME_IN_MEDIA',
        'shares': 'nickname,placing',
        'text': 'You agree …',
        'textVersion': '2026-10-17',
        'granted': false,
      },
    ]);

    final offers = await repository.mediaConsentOffers('aaa111');

    expect(wire.calls.single, 'GET /missions/media-consents');
    expect(wire.queries.single, {'tournamentId': 'aaa111'});
    expect(offers[0].purpose, SponsorConsentPurpose.winnerBadge);
    expect(offers[0].isGranted, isTrue);
    expect(offers[0].consentId, 31);
    expect(
      offers[0].grantedAt,
      DateTime.fromMillisecondsSinceEpoch(1920000000000),
    );
    expect(offers[0].place, 2);
    expect(offers[1].purpose, SponsorConsentPurpose.nameInMedia);
    expect(offers[1].isGranted, isFalse);
    expect(offers[1].consentId, isNull);
    expect(offers[1].grantedAt, isNull);
  });

  test('a purpose the build does not know reads as unknown', () async {
    wire.answer = jsonEncode([
      {'campaignId': 7, 'tournamentId': 'aaa111', 'purpose': 'SOMETHING_NEW'},
    ]);

    final offers = await repository.mediaConsentOffers('aaa111');

    expect(offers.single.purpose, SponsorConsentPurpose.unknown);
  });

  test('a grant posts only the campaign and the purpose', () async {
    wire.answer = jsonEncode({
      'id': 31,
      'purpose': 'NAME_IN_MEDIA',
      'grantedAt': 1920000000000,
      'campaignId': 7,
    });

    final consent = await repository.grantMediaConsent(
      7,
      SponsorConsentPurpose.nameInMedia,
    );

    expect(wire.calls.single, 'POST /missions/media-consents');
    expect(wire.bodies.single, {'campaignId': 7, 'purpose': 'NAME_IN_MEDIA'});
    expect(consent.id, 31);
    expect(consent.campaignId, 7);
  });

  test('a brand reads its own list, with who agreed', () async {
    wire.answer = jsonEncode([
      {
        'id': 31,
        'purpose': 'WINNER_BADGE',
        'nickname': 'ana',
        'campaignId': 7,
        'grantedAt': 1920000000000,
      },
      {'id': 32, 'purpose': 'NEWSLETTER', 'grantedAt': 1920000000000},
    ]);

    final rows = await repository.brandConsents('nordwing');

    expect(wire.calls.single, 'GET /brands/nordwing/consents');
    expect(rows[0].nickname, 'ana');
    expect(rows[0].campaignId, 7);
    expect(rows[1].nickname, isNull);
    expect(rows[1].campaignId, isNull);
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

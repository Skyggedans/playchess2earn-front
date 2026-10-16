import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// The campaign's checks on the wire: five rows on the detail read and on the
/// attach answer, absent everywhere else, with a word this build predates
/// arriving as unknown rather than as a failure.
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

  test('the detail read carries a verdict and a code per gate', () async {
    wire.answer = jsonEncode({
      'id': 7,
      'name': 'Spring',
      'status': 'LIVE',
      'checks': [
        {'gate': 1, 'status': 'PASS', 'code': 'CATEGORY_ALLOWED'},
        {'gate': 2, 'status': 'BLOCK', 'code': 'YOUTH_MONEY_MISSION'},
        {'gate': 5, 'status': 'WARN', 'code': 'ESCROW_FROM_THE_FUTURE'},
      ],
    });

    final campaign = await repository.campaign('nordwing', 7);

    expect(campaign.checks.map((check) => check.gate), [1, 2, 5]);
    expect(campaign.checks[0].status, CampaignCheckStatus.pass);
    expect(campaign.checks[0].code, CampaignCheckCode.categoryAllowed);
    expect(campaign.checks[1].status, CampaignCheckStatus.block);
    expect(campaign.checks[1].code, CampaignCheckCode.youthMoneyMission);
    expect(campaign.checks[2].status, CampaignCheckStatus.warn);
    expect(campaign.checks[2].code, CampaignCheckCode.unknown);
  });

  test(
    'the attach answer is the detail read, so it carries them too',
    () async {
      wire.answer = jsonEncode({
        'id': 7,
        'name': 'Spring',
        'status': 'DRAFT',
        'checks': [
          {'gate': 4, 'status': 'WARN', 'code': 'WINNERS_OPT_IN'},
        ],
      });

      final campaign = await repository.attachEvents('nordwing', 7, ['aaa111']);

      expect(campaign.checks.single.code, CampaignCheckCode.winnersOptIn);
    },
  );

  test('a read without checks has none', () async {
    wire.answer = jsonEncode({'id': 7, 'name': 'Spring', 'status': 'DRAFT'});

    final campaign = await repository.campaign('nordwing', 7);

    expect(campaign.checks, isEmpty);
  });
}

class _Wire implements HttpClientAdapter {
  String answer = '{}';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    answer,
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

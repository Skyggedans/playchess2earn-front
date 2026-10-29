import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/application/brand_statement_controller.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';

/// The statement's two calls on the wire they really travel, and the rows as
/// the server writes them — a null field is left out of the JSON, not sent as
/// null, and a kind newer than this build must not blank the page.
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

  test(
    'a page is read with its campaign and cursor, and rows are mapped',
    () async {
      wire.answer = jsonEncode({
        'items': [
          {
            'id': 901,
            'at': 1791795600000,
            'kind': 'BOOST_PAID',
            'amount': -300.5,
            'tournamentId': 'abc',
            'tournamentName': 'Nordwing Open',
            'payer': 'm.lindqvist',
            'mixed': true,
          },
          {
            'id': 900,
            'at': 1791795500000,
            'kind': 'SOMETHING_NEW',
            'amount': 12,
            'payer': 'm.lindqvist',
            'mixed': false,
          },
        ],
        'size': 50,
        'hasMore': true,
        'nextCursor': '1791795500000000:900',
      });

      final page = await repository.statement(
        'nordwing',
        campaignId: 7,
        after: '1791795700000000:902',
      );

      expect(wire.calls.single, 'GET /brands/nordwing/statement');
      expect(wire.queries.single, {
        'campaignId': 7,
        'after': '1791795700000000:902',
        'size': 50,
      });
      expect(page.hasMore, isTrue);
      expect(page.nextCursor, '1791795500000000:900');
      expect(page.items.first.id, 901);
      expect(page.items.first.kind.name, 'boostPaid');
      expect(page.items.first.amount, -300.5);
      expect(page.items.first.isMixed, isTrue);
      expect(page.items.first.tournamentName, 'Nordwing Open');
      expect(page.items.first.campaignId, isNull);
      expect(page.items.first.campaignName, isNull);
      expect(
        page.items.first.at,
        DateTime.fromMillisecondsSinceEpoch(1791795600000),
      );
      expect(page.items.last.kind.name, 'unknown');
    },
  );

  test(
    'no campaign filter and no cursor leave both out of the query',
    () async {
      wire.answer = jsonEncode({'items': <Object>[], 'size': 50});

      final page = await repository.statement('nordwing');

      expect(wire.queries.single.containsKey('campaignId'), isFalse);
      expect(wire.queries.single.containsKey('after'), isFalse);
      expect(page.items, isEmpty);
      expect(page.hasMore, isFalse);
      expect(page.nextCursor, isNull);
    },
  );

  test('the CSV comes back as the text the server sent, whole', () async {
    wire.answer = 'at,kind\r\n2026-10-16T12:00:00Z,"MISSION_PAID"\r\n';
    wire.contentType = 'text/csv; charset=UTF-8';

    final csv = await repository.statementCsv('nordwing', campaignId: 7);

    expect(csv.text, wire.answer);
    expect(csv.isTruncated, isFalse);
    expect(wire.calls.single, 'GET /brands/nordwing/statement.csv');
    expect(wire.queries.single, {'campaignId': 7});
    expect(wire.accepts.single, 'text/csv');
  });

  test('a download the server cut short says so, off its own header', () async {
    wire.answer = 'at,kind\r\n';
    wire.contentType = 'text/csv; charset=UTF-8';
    wire.truncated = 'true';

    final csv = await repository.statementCsv('nordwing');

    expect(csv.isTruncated, isTrue);
  });

  test('the file is named after the brand, and the campaign when chosen', () {
    expect(statementFilename('nordwing', null), 'nordwing-statement.csv');
    expect(statementFilename('nordwing', 7), 'nordwing-statement-7.csv');
  });
}

class _Wire implements HttpClientAdapter {
  final List<String> calls = [];
  final List<Map<String, dynamic>> queries = [];
  final List<Object?> accepts = [];

  String answer = '{}';
  String contentType = Headers.jsonContentType;
  String? truncated;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${options.method} ${options.path}');
    queries.add(options.queryParameters);
    accepts.add(options.headers['Accept']);

    return ResponseBody.fromString(
      answer,
      200,
      headers: {
        Headers.contentTypeHeader: [contentType],
        if (truncated != null) 'x-statement-truncated': [truncated!],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_admin_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_admin_repository_impl.dart';

/// The reviewers' calls, checked on the wire they really travel: the path, the
/// verb and the body. A reject that sent its reason under the wrong key would
/// be accepted by the server and silently lose the audit entry.
void main() {
  late _Wire wire;
  late SponsorAdminRepositoryImpl repository;

  setUp(() {
    wire = _Wire();
    repository = SponsorAdminRepositoryImpl(
      api: SponsorAdminApi(
        Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = wire,
        baseUrl: 'http://test',
      ),
    );
  });

  test('the brand queue is read from the pending list and mapped', () async {
    wire.answer = jsonEncode([
      {
        'slug': 'skybet',
        'name': 'SKYBET',
        'category': 'BETTING',
        'categoryLabel': 'Betting',
        'categoryPolicy': 'REVIEW',
        'submittedAt': 1791795600000,
        'members': 2,
      },
    ]);

    final brands = await repository.pendingBrands();

    expect(wire.calls.single, 'GET /admin/sponsors/pending');
    expect(brands.single.slug, 'skybet');
    expect(brands.single.members, 2);
    expect(
      brands.single.submittedAt,
      DateTime.fromMillisecondsSinceEpoch(1791795600000),
    );
    expect(brands.single.logoUrl, isNull);
  });

  test('verifying posts to the brand\'s verify path', () async {
    await repository.verifyBrand('skybet');

    expect(wire.calls.single, 'POST /admin/sponsors/skybet/verify');
  });

  test('rejecting a brand sends the reason as `reason`', () async {
    await repository.rejectBrand('skybet', reason: 'Not licensed');

    expect(wire.calls.single, 'POST /admin/sponsors/skybet/reject');
    expect(wire.bodies.single, {'reason': 'Not licensed'});
  });

  test('rejecting a brand without a reason sends no reason key', () async {
    await repository.rejectBrand('skybet');

    expect(wire.bodies.single, isNot(contains('reason')));
  });

  test('the quiz queue keeps the answer key and the brand', () async {
    wire.answer = jsonEncode([
      {
        'missionId': 31,
        'title': 'About Nordwing',
        'status': 'PENDING_REVIEW',
        'passScore': 1,
        'editable': false,
        'brandSlug': 'nordwing',
        'brandName': 'NORDWING',
        'questions': [
          {
            'prompt': 'Where does it fly?',
            'options': ['Nowhere', 'Scandinavia'],
            'correctIndex': 1,
          },
        ],
        'codesLeft': 0,
        'codesTotal': 0,
      },
    ]);

    final quizzes = await repository.pendingQuizzes();

    expect(wire.calls.single, 'GET /admin/sponsors/quizzes/pending');
    expect(quizzes.single.brandSlug, 'nordwing');
    expect(quizzes.single.brandName, 'NORDWING');
    expect(quizzes.single.questions.single.correctIndex, 1);
  });

  test('approving posts to the mission\'s approve path', () async {
    await repository.approveQuiz(31);

    expect(wire.calls.single, 'POST /admin/sponsors/quizzes/31/approve');
  });

  test('rejecting a quiz sends the note as `note`', () async {
    await repository.rejectQuiz(31, note: 'Two right answers');

    expect(wire.calls.single, 'POST /admin/sponsors/quizzes/31/reject');
    expect(wire.bodies.single, {'note': 'Two right answers'});
  });
}

/// Answers every call with [answer] and remembers what it was asked.
class _Wire implements HttpClientAdapter {
  final List<String> calls = [];
  final List<Map<String, dynamic>> bodies = [];

  String answer = '{}';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${options.method} ${options.path}');

    final data = options.data;

    if (data is Map<String, dynamic>) bodies.add(data);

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

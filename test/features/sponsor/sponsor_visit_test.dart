import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/record_sponsor_page_open_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/record_sponsor_perk_copy_use_case.dart';

import 'sponsor_fakes.dart';

/// Answers every request with [_statusCode], and remembers each one.
class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this._statusCode);

  final int _statusCode;

  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    return ResponseBody.fromString('', _statusCode);
  }

  @override
  void close({bool force = false}) {}
}

SponsorRepositoryImpl _repositoryOver(Dio dio) => SponsorRepositoryImpl(
  api: SponsorApi(dio, baseUrl: 'https://api.example.com'),
  brandApi: BrandApi(dio, baseUrl: 'https://api.example.com'),
  missionApi: MissionApi(dio, baseUrl: 'https://api.example.com'),
);

void main() {
  group('the wire', () {
    late _RecordingAdapter adapter;
    late SponsorRepositoryImpl repository;

    setUp(() {
      adapter = _RecordingAdapter(204);
      repository = _repositoryOver(Dio()..httpClientAdapter = adapter);
    });

    test(
      'a page open is a body-less POST to the brand\'s visit path',
      () async {
        await repository.recordPageOpen('nordwing');

        final request = adapter.requests.single;

        expect(request.method, 'POST');
        expect(request.uri.path, '/sponsors/nordwing/visit');
        expect(request.data, isNull);
      },
    );

    test('a promo-code copy is a body-less POST to its own path', () async {
      await repository.recordPerkCopy('nordwing');

      final request = adapter.requests.single;

      expect(request.method, 'POST');
      expect(request.uri.path, '/sponsors/nordwing/perk/copy');
      expect(request.data, isNull);
    });
  });

  group('the use cases', () {
    late FakeSponsorRepository repository;

    setUp(() => repository = FakeSponsorRepository());

    test('opening a page counts it against that brand', () async {
      await RecordSponsorPageOpenUseCase(repository: repository)('nordwing');

      expect(repository.pageOpenCalls, ['nordwing']);
    });

    test('copying a promo code counts it against that brand', () async {
      await RecordSponsorPerkCopyUseCase(repository: repository)('nordwing');

      expect(repository.perkCopyCalls, ['nordwing']);
    });

    test('a page open the server refuses never reaches the page', () async {
      // Counting is the brand's business, not the visitor's: offline, refused
      // or timed out, the page has already drawn and stays drawn.
      repository.failWith = DioException.connectionError(
        requestOptions: RequestOptions(),
        reason: 'offline',
      );

      await expectLater(
        RecordSponsorPageOpenUseCase(repository: repository)('nordwing'),
        completes,
      );
    });

    test('a copy the server refuses still leaves the code copied', () async {
      repository.failWith = Exception('500');

      await expectLater(
        RecordSponsorPerkCopyUseCase(repository: repository)('nordwing'),
        completes,
      );
    });
  });
}

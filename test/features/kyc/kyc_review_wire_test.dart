import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/kyc/data/api/kyc_review_api.dart';
import 'package:playchess2earn/src/features/kyc/data/repositories/kyc_review_repository_impl.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/domain/errors/kyc_review_exception.dart';

/// `/admin/kyc/**` in miniature: records the request and its JSON body and
/// answers with a canned status and body.
class _KycServer implements HttpClientAdapter {
  _KycServer({this.statusCode = 200, required this.response});

  final int statusCode;
  final Object response;

  RequestOptions? request;
  Object? body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;

    if (requestStream != null) {
      final bytes = await requestStream.fold<List<int>>(
        [],
        (all, chunk) => all..addAll(chunk),
      );

      body = jsonDecode(utf8.decode(bytes));
    }

    return ResponseBody.fromString(
      jsonEncode(response),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

KycReviewRepositoryImpl _repository(_KycServer server) =>
    KycReviewRepositoryImpl(
      api: KycReviewApi(
        // JSON by default, as the app's client is: a body goes as its toJson.
        Dio(BaseOptions(contentType: Headers.jsonContentType))
          ..httpClientAdapter = server,
        baseUrl: 'http://api.test',
      ),
    );

Map<String, Object?> _row({
  String status = 'PENDING',
  int? duplicateOfUserId,
}) => {
  'id': 11,
  'userId': 7,
  'nickname': 'Magnus',
  'email': 'magnus@example.com',
  'status': status,
  'submittedAt': 1764000000000,
  'decidedAt': null,
  'reviewedBy': null,
  'decisionNote': null,
  'documents': [
    {
      'kind': 'ID_DOCUMENT',
      'status': 'UPLOADED',
      'contentType': 'image/jpeg',
      'sizeBytes': 1200,
      'uploadedAt': 1764000000000,
      'rejectionReason': null,
      'fileName': 'passport.jpg',
      'isAvailable': true,
    },
    {
      'kind': 'SELFIE',
      'status': 'UPLOADED',
      'contentType': 'image/jpeg',
      'sizeBytes': 900,
      'uploadedAt': 1764000000000,
      'rejectionReason': null,
      'fileName': null,
      'available': false,
    },
  ],
  'duplicateOfUserId': ?duplicateOfUserId,
};

const _approval = KycApproval(
  country: 'DE',
  documentType: .residencePermit,
  documentNumber: 'C01X00T47',
);

void main() {
  test('the queue asks for its status by the server\'s word', () async {
    final server = _KycServer(response: [_row(status: 'DUPLICATE_SUSPECTED')]);

    final queue = await _repository(server).queue(.duplicateSuspected);

    expect(server.request?.path, '/admin/kyc');
    expect(server.request?.queryParameters, {'status': 'DUPLICATE_SUSPECTED'});
    expect(queue.single.status, KycVerificationStatus.duplicateSuspected);
  });

  test(
    'a row reads with its documents, and either spelling of available',
    () async {
      final server = _KycServer(response: [_row()]);

      final review = (await _repository(server).queue(.pending)).single;

      expect(review.id, 11);
      expect(review.userId, 7);
      expect(review.nickname, 'Magnus');
      expect(review.status, KycVerificationStatus.pending);
      expect(review.canApprove, isTrue);
      expect(review.duplicateOfUserId, isNull);
      expect(
        review.submittedAt,
        DateTime.fromMillisecondsSinceEpoch(1764000000000),
      );
      expect(review.documentOf(.idDocument)?.isAvailable, isTrue);
      expect(review.documentOf(.idDocument)?.fileName, 'passport.jpg');
      expect(review.documentOf(.selfie)?.isAvailable, isFalse);
    },
  );

  test('approving posts the country, the type and the number', () async {
    final server = _KycServer(response: _row(status: 'APPROVED'));

    final decided = await _repository(server).approve(11, _approval);

    expect(server.request?.method, 'POST');
    expect(server.request?.path, '/admin/kyc/11/approve');
    expect(server.body, {
      'country': 'DE',
      'documentType': 'RESIDENCE_PERMIT',
      'documentNumber': 'C01X00T47',
    });
    expect(decided.status, KycVerificationStatus.approved);
  });

  test(
    'an approval held as a duplicate reads with the account it matched',
    () async {
      final server = _KycServer(
        response: _row(status: 'DUPLICATE_SUSPECTED', duplicateOfUserId: 3),
      );

      final decided = await _repository(server).approve(11, _approval);

      expect(decided.isDuplicateSuspected, isTrue);
      expect(decided.canApprove, isFalse);
      expect(decided.duplicateOfUserId, 3);
    },
  );

  test('every document type crosses by the server\'s word', () async {
    final words = <String>[];

    for (final type in KycIdDocumentType.values) {
      final server = _KycServer(response: _row(status: 'APPROVED'));

      await _repository(
        server,
      ).approve(11, _approval.copyWith(documentType: type));

      words.add(
        (server.body! as Map<String, Object?>)['documentType']! as String,
      );
    }

    expect(words, [
      'PASSPORT',
      'ID_CARD',
      'DRIVING_LICENCE',
      'RESIDENCE_PERMIT',
    ]);
  });

  test('rejecting leaves out the reasons nobody wrote', () async {
    final server = _KycServer(response: _row(status: 'REJECTED'));

    await _repository(
      server,
    ).reject(11, const KycRejection(note: 'Another account holds it.'));

    expect(server.request?.path, '/admin/kyc/11/reject');
    expect(server.body, {'note': 'Another account holds it.'});
  });

  test('a document link is asked for by kind', () async {
    final server = _KycServer(
      response: {
        'url': 'https://files.test/signed',
        'expiresAt': 1764000300000,
        'contentType': 'image/jpeg',
      },
    );

    final url = await _repository(
      server,
    ).documentUrl(11, KycDocumentKind.selfie);

    expect(server.request?.path, '/admin/kyc/11/documents/SELFIE');
    expect(url, 'https://files.test/signed');
  });

  test('a refusal carries the status and the server\'s sentence', () async {
    final server = _KycServer(
      statusCode: 503,
      response: {
        'code': 503,
        'message': 'Document fingerprinting is not configured',
      },
    );

    await expectLater(
      _repository(server).approve(11, _approval),
      throwsA(
        isA<KycReviewException>()
            .having((e) => e.statusCode, 'statusCode', 503)
            .having(
              (e) => e.message,
              'message',
              'Document fingerprinting is not configured',
            ),
      ),
    );
  });
}

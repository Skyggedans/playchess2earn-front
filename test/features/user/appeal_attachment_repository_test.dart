import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/data/api/tribunal_api.dart';
import 'package:playchess2earn/src/features/user/data/models/appeal_attachment.dart';
import 'package:playchess2earn/src/features/user/data/repositories/tribunal_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/appeal_evidence.dart';

/// The wire, as far as attachments go; anything else is a miswiring.
class _Api implements TribunalApi {
  MultipartFile? sent;
  int? sentTo;

  @override
  Future<AppealAttachmentModel> uploadAppealAttachment({
    required int appealCaseId,
    required MultipartFile file,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    sentTo = appealCaseId;
    sent = file;
    onSendProgress?.call(0, 0);
    onSendProgress?.call(250, 1000);
    onSendProgress?.call(1000, 1000);

    return const AppealAttachmentModel(
      id: 31,
      fileName: 'prep.pgn',
      contentType: 'text/plain; charset=utf-8',
      sizeBytes: 1000,
      uploadedAt: 1700000000000,
    );
  }

  @override
  Future<AppealAttachmentsModel> getAppealAttachments({
    required int appealCaseId,
    CancelToken? cancelToken,
  }) async => const AppealAttachmentsModel(
    attachments: [
      AppealAttachmentModel(id: 31, contentType: 'image/png', sizeBytes: 12),
    ],
    maxFiles: 5,
    maxFileBytes: 10485760,
    acceptedContentTypes: ['image/png'],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

void main() {
  test('a file goes up as one multipart part with its declared type, and its '
      'progress is told as a share of the file', () async {
    final api = _Api();
    final repository = TribunalRepositoryImpl(api: api);
    final shares = <double>[];

    final saved = await repository.uploadAppealAttachment(
      appealCaseId: 1600,
      file: AppealEvidenceFile(
        name: 'prep.pgn',
        bytes: Uint8List(1000),
        contentType: 'text/plain',
      ),
      onProgress: shares.add,
    );

    expect(api.sentTo, 1600);
    expect(api.sent?.filename, 'prep.pgn');
    expect(api.sent?.contentType?.mimeType, 'text/plain');
    // A total of zero says nothing about progress, so nothing is reported.
    expect(shares, [0.25, 1.0]);
    expect(saved.id, 31);
    expect(
      saved.uploadedAt,
      DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
  });

  test(
    'the list keeps a file with no name and no time as exactly that',
    () async {
      final list = await TribunalRepositoryImpl(
        api: _Api(),
      ).getAppealAttachments(appealCaseId: 1600);

      expect(list.attachments.single.fileName, isNull);
      expect(list.attachments.single.uploadedAt, isNull);
      expect(list.maxFiles, 5);
      expect(list.hasRoom, isTrue);
    },
  );
}

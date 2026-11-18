import 'package:playchess2earn/src/features/user/domain/appeal_evidence.dart';
import 'package:playchess2earn/src/features/user/domain/entities/appeal_attachment.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

/// Attaches one file to the caller's open appeal, reporting how much is sent.
class UploadAppealAttachmentUseCase {
  const UploadAppealAttachmentUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<AppealAttachment> call({
    required int appealCaseId,
    required AppealEvidenceFile file,
    void Function(double sent)? onProgress,
  }) => _repository.uploadAppealAttachment(
    appealCaseId: appealCaseId,
    file: file,
    onProgress: onProgress,
  );
}

import 'package:playchess2earn/src/features/user/domain/entities/appeal_attachment.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

/// The files attached to one appeal, for its appellant.
class GetAppealAttachmentsUseCase {
  const GetAppealAttachmentsUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<AppealAttachments> call({required int appealCaseId}) =>
      _repository.getAppealAttachments(appealCaseId: appealCaseId);
}

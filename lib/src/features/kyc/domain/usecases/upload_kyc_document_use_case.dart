import 'dart:typed_data';

import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/repositories/kyc_repository.dart';

class UploadKycDocumentUseCase {
  const UploadKycDocumentUseCase({required this._repository});

  final KycRepository _repository;

  Future<KycStanding> call({
    required KycDocumentKind kind,
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) => _repository.uploadDocument(
    kind: kind,
    bytes: bytes,
    filename: filename,
    contentType: contentType,
  );
}

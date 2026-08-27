import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:playchess2earn/src/features/kyc/data/api/kyc_api.dart';
import 'package:playchess2earn/src/features/kyc/data/mappers/kyc_mapper.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/repositories/kyc_repository.dart';

class KycRepositoryImpl implements KycRepository {
  const KycRepositoryImpl({required this._api});

  final KycApi _api;

  @override
  Future<KycStanding> getStanding() async =>
      kycStandingModelToEntity(await _api.getStanding());

  @override
  Future<KycStanding> uploadDocument({
    required KycDocumentKind kind,
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) async {
    final model = await _api.uploadDocument(
      kind: encodeKycDocumentKind(kind),
      file: MultipartFile.fromBytes(
        bytes,
        filename: filename,
        // Stated rather than guessed from the extension: the server checks the
        // declared type against the bytes, and a wrong claim is refused.
        contentType: MediaType.parse(contentType),
      ),
    );

    return kycStandingModelToEntity(model);
  }

  @override
  Future<KycStanding> submit() async =>
      kycStandingModelToEntity(await _api.submit());
}

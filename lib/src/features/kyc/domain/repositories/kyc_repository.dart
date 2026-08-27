import 'dart:typed_data';

import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';

abstract interface class KycRepository {
  Future<KycStanding> getStanding();

  /// Replaces whatever was there of the same [kind].
  Future<KycStanding> uploadDocument({
    required KycDocumentKind kind,
    required Uint8List bytes,
    required String filename,
    required String contentType,
  });

  Future<KycStanding> submit();
}

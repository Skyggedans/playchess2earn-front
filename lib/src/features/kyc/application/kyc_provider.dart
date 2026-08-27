import 'dart:typed_data';

import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/kyc/data/api/kyc_api.dart';
import 'package:playchess2earn/src/features/kyc/data/repositories/kyc_repository_impl.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/repositories/kyc_repository.dart';
import 'package:playchess2earn/src/features/kyc/domain/usecases/get_kyc_standing_use_case.dart';
import 'package:playchess2earn/src/features/kyc/domain/usecases/submit_kyc_use_case.dart';
import 'package:playchess2earn/src/features/kyc/domain/usecases/upload_kyc_document_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'kyc_provider.g.dart';

@riverpod
KycRepository kycRepository(Ref ref) => KycRepositoryImpl(
  api: KycApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetKycStandingUseCase getKycStandingUseCase(Ref ref) =>
    GetKycStandingUseCase(repository: ref.read(kycRepositoryProvider));

@riverpod
UploadKycDocumentUseCase uploadKycDocumentUseCase(Ref ref) =>
    UploadKycDocumentUseCase(repository: ref.read(kycRepositoryProvider));

@riverpod
SubmitKycUseCase submitKycUseCase(Ref ref) =>
    SubmitKycUseCase(repository: ref.read(kycRepositoryProvider));

/// Where the caller stands. Polled while a review is open — the decision is a
/// person's, so nothing pushes it.
@riverpod
Future<KycStanding> kycStanding(Ref ref) =>
    ref.read(getKycStandingUseCaseProvider).call();

/// Uploading and submitting. keepAlive so an upload outlives the tile that
/// started it.
@Riverpod(keepAlive: true)
class KycActions extends _$KycActions {
  @override
  void build() {}

  Future<void> upload({
    required KycDocumentKind kind,
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) async {
    await ref
        .read(uploadKycDocumentUseCaseProvider)
        .call(
          kind: kind,
          bytes: bytes,
          filename: filename,
          contentType: contentType,
        );

    ref.invalidate(kycStandingProvider);
  }

  Future<void> submit() async {
    await ref.read(submitKycUseCaseProvider).call();

    ref.invalidate(kycStandingProvider);
  }
}

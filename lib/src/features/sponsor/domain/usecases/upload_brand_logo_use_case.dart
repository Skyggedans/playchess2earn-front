import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class UploadBrandLogoUseCase {
  const UploadBrandLogoUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<Brand> call(
    String slug,
    List<int> bytes, {
    required String filename,
    required String contentType,
  }) => _repository.uploadLogo(
    slug,
    bytes,
    filename: filename,
    contentType: contentType,
  );
}

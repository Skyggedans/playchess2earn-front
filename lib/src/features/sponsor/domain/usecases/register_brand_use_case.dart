import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class RegisterBrandUseCase {
  const RegisterBrandUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<Brand> call({
    required String name,
    required String category,
    String? legalName,
    String? about,
    String? website,
    String? headquarters,
  }) => _repository.register(
    name: name,
    category: category,
    legalName: legalName,
    about: about,
    website: website,
    headquarters: headquarters,
  );
}

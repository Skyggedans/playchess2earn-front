import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_admin_api.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_admin_repository.dart';

class SponsorAdminRepositoryImpl implements SponsorAdminRepository {
  const SponsorAdminRepositoryImpl({required this._api});

  // ignore: unused_field
  final SponsorAdminApi _api;

  @override
  Future<List<SponsorPendingBrand>> pendingBrands() =>
      throw UnimplementedError();

  @override
  Future<void> verifyBrand(String slug) => throw UnimplementedError();

  @override
  Future<void> rejectBrand(String slug, {String? reason}) =>
      throw UnimplementedError();

  @override
  Future<List<SponsorQuiz>> pendingQuizzes() => throw UnimplementedError();

  @override
  Future<void> approveQuiz(int missionId) => throw UnimplementedError();

  @override
  Future<void> rejectQuiz(int missionId, {String? note}) =>
      throw UnimplementedError();
}

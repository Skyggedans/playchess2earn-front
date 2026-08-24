import 'package:playchess2earn/src/features/user/domain/entities/profile_activity.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/profile_activity_repository.dart';

class GetProfileActivityUseCase {
  const GetProfileActivityUseCase({required this._repository});

  final ProfileActivityRepository _repository;

  Future<List<ProfileActivity>> call({
    required int userId,
    DateTime? before,
    int? limit,
  }) => _repository.getActivity(userId: userId, before: before, limit: limit);
}

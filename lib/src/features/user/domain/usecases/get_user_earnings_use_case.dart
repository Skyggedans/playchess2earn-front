import 'package:playchess2earn/src/features/user/domain/entities/profile_activity.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/profile_activity_repository.dart';

class GetUserEarningsUseCase {
  const GetUserEarningsUseCase({required this._repository});

  final ProfileActivityRepository _repository;

  Future<UserEarnings> call({required int userId}) =>
      _repository.getEarnings(userId: userId);
}

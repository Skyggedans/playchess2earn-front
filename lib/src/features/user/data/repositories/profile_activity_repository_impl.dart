import 'package:playchess2earn/src/features/user/data/api/profile_activity_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/profile_activity_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_activity.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/profile_activity_repository.dart';

class ProfileActivityRepositoryImpl implements ProfileActivityRepository {
  ProfileActivityRepositoryImpl({required this._api});

  final ProfileActivityApi _api;

  @override
  Future<List<ProfileActivity>> getActivity({
    required int userId,
    DateTime? before,
    int? limit,
  }) async {
    final models = await _api.getActivity(
      userId: userId,
      before: before?.millisecondsSinceEpoch,
      limit: limit,
    );

    return models
        .map(profileActivityModelToEntity)
        // A kind this build has never heard of is dropped rather than drawn as
        // a blank row: the server's list grows independently of app releases.
        .where((activity) => activity.kind != ProfileActivityKind.unknown)
        .toList();
  }

  @override
  Future<UserEarnings> getEarnings({required int userId}) async {
    final model = await _api.getEarnings(userId: userId);

    return userEarningsModelToEntity(model);
  }
}

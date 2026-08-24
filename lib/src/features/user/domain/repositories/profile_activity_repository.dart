import 'package:playchess2earn/src/features/user/domain/entities/profile_activity.dart';

abstract interface class ProfileActivityRepository {
  /// One page of the activity feed, newest first. [before] is exclusive.
  Future<List<ProfileActivity>> getActivity({
    required int userId,
    DateTime? before,
    int? limit,
  });

  Future<UserEarnings> getEarnings({required int userId});
}

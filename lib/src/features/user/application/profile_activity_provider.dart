import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/profile_activity_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/profile_activity_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_activity.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/profile_activity_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_profile_activity_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_user_earnings_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_activity_provider.g.dart';

/// How many activity rows one page holds. Matches the backend's own default.
const profileActivityPageSize = 20;

/// Both endpoints are public reads, but they answer DIFFERENTLY for the owner —
/// the server decides what a viewer may see from the token. So the authorized
/// Dio, not the plain one: with no token the owner would get the visitor's
/// feed, money fields and all missing, on their own profile.
@riverpod
ProfileActivityRepository profileActivityRepository(Ref ref) =>
    ProfileActivityRepositoryImpl(
      api: ProfileActivityApi(
        ref.read(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

@riverpod
GetProfileActivityUseCase getProfileActivityUseCase(Ref ref) =>
    GetProfileActivityUseCase(
      repository: ref.read(profileActivityRepositoryProvider),
    );

@riverpod
GetUserEarningsUseCase getUserEarningsUseCase(Ref ref) =>
    GetUserEarningsUseCase(
      repository: ref.read(profileActivityRepositoryProvider),
    );

/// The newest page of a profile's activity feed.
@riverpod
Future<List<ProfileActivity>> profileActivity(Ref ref, int userId) => ref
    .read(getProfileActivityUseCaseProvider)
    .call(userId: userId, limit: profileActivityPageSize);

/// A profile's lifetime winnings, for the header's Total Winnings figure.
@riverpod
Future<UserEarnings> userEarnings(Ref ref, int userId) =>
    ref.read(getUserEarningsUseCaseProvider).call(userId: userId);

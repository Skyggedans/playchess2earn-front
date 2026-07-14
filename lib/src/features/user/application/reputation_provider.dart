import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/user/data/api/reputation_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/reputation_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/reputation_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_reputation_events_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_reputation_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'reputation_provider.g.dart';

/// The `/user/{id}/reputation` endpoints are public reads, so the repository
/// uses the plain (unauthenticated) Dio.
@riverpod
ReputationRepository reputationRepository(Ref ref) => ReputationRepositoryImpl(
  api: ReputationApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetReputationUseCase getReputationUseCase(Ref ref) =>
    GetReputationUseCase(repository: ref.read(reputationRepositoryProvider));

@riverpod
GetReputationEventsUseCase getReputationEventsUseCase(Ref ref) =>
    GetReputationEventsUseCase(
      repository: ref.read(reputationRepositoryProvider),
    );

/// A profile user's current reputation standing (score + 12-month trend).
@riverpod
Future<Reputation> reputation(Ref ref, int userId) =>
    ref.read(getReputationUseCaseProvider).call(userId: userId);

/// A profile user's reputation history (newest first).
@riverpod
Future<List<ReputationEvent>> reputationEvents(Ref ref, int userId) =>
    ref.read(getReputationEventsUseCaseProvider).call(userId: userId);

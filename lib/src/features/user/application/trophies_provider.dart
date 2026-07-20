import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/user/data/api/trophies_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/trophy_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/trophy_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_trophies_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'trophies_provider.g.dart';

/// `/user/{id}/trophies` is a public read — trophies show on anyone's profile —
/// so the repository uses the plain (unauthenticated) Dio, like reputation.
@riverpod
TrophyRepository trophyRepository(Ref ref) => TrophyRepositoryImpl(
  api: TrophiesApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetTrophiesUseCase getTrophiesUseCase(Ref ref) =>
    GetTrophiesUseCase(repository: ref.read(trophyRepositoryProvider));

/// A profile user's trophies, in catalog order (locked ones included).
@riverpod
Future<List<Trophy>> trophies(Ref ref, int userId) =>
    ref.read(getTrophiesUseCaseProvider).call(userId: userId);

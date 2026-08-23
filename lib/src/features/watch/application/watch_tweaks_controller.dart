import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/watch/data/datasources/watch_tweaks_local_datasource.dart';
import 'package:playchess2earn/src/features/watch/data/repositories/watch_tweaks_repository_impl.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_tweaks.dart';
import 'package:playchess2earn/src/features/watch/domain/enums/watch_accent.dart';
import 'package:playchess2earn/src/features/watch/domain/repositories/watch_tweaks_repository.dart';
import 'package:playchess2earn/src/features/watch/domain/usecases/get_watch_tweaks_use_case.dart';
import 'package:playchess2earn/src/features/watch/domain/usecases/save_watch_tweaks_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'watch_tweaks_controller.g.dart';

@riverpod
WatchTweaksRepository watchTweaksRepository(Ref ref) =>
    const WatchTweaksRepositoryImpl(
      localDataSource: WatchTweaksLocalDataSource(),
    );

@riverpod
GetWatchTweaksUseCase getWatchTweaksUseCase(Ref ref) =>
    GetWatchTweaksUseCase(repository: ref.read(watchTweaksRepositoryProvider));

@riverpod
SaveWatchTweaksUseCase saveWatchTweaksUseCase(Ref ref) =>
    SaveWatchTweaksUseCase(repository: ref.read(watchTweaksRepositoryProvider));

/// How this viewer has arranged the hub.
///
/// Synchronous state with an asynchronous load behind it: the page needs a
/// layout on its very first frame, and the stored one arrives a tick later —
/// so the default renders immediately and is replaced once preferences answer.
/// Every change is applied at once and written in the background; a layout
/// toggle that waited for a disk write would feel broken.
@riverpod
class WatchTweaksController extends _$WatchTweaksController {
  @override
  WatchTweaks build() {
    ref
        .read(getWatchTweaksUseCaseProvider)
        .call()
        .then((stored) => state = stored)
        .ignore();

    return const WatchTweaks();
  }

  void setDensity(LiveCardDensity density) =>
      _apply(state.copyWith(density: density));

  void setFeatured({required bool isShown}) =>
      _apply(state.copyWith(hasFeatured: isShown));

  void setRail({required bool isShown}) =>
      _apply(state.copyWith(hasRail: isShown));

  void setAccent(WatchAccent accent) => _apply(state.copyWith(accent: accent));

  void _apply(WatchTweaks tweaks) {
    state = tweaks;

    ref.read(saveWatchTweaksUseCaseProvider).call(tweaks).ignore();
  }
}

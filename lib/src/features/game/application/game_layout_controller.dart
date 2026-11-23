import 'package:playchess2earn/src/features/game/data/datasources/game_layout_local_datasource.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_layout_repository_impl.dart';
import 'package:playchess2earn/src/features/game/domain/enums/compact_game_layout.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_layout_repository.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/get_game_layout_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/save_game_layout_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'game_layout_controller.g.dart';

/// The layout a compact tier actually gets: [preference], with Auto seating
/// the players around the board on a tablet as on a phone.
///
/// A tablet's Auto used to stack them in the header, which with the clocks,
/// the score row, the rematch and the audience came to five rows over the
/// board (EG-799). Stacked stays a choice, now in two rows.
CompactGameLayout resolveCompactLayout(CompactGameLayout preference) =>
    switch (preference) {
      .auto => .split,
      _ => preference,
    };

@riverpod
GameLayoutRepository gameLayoutRepository(Ref ref) =>
    const GameLayoutRepositoryImpl(
      localDataSource: GameLayoutLocalDataSource(),
    );

@riverpod
GetGameLayoutUseCase getGameLayoutUseCase(Ref ref) =>
    GetGameLayoutUseCase(repository: ref.read(gameLayoutRepositoryProvider));

@riverpod
SaveGameLayoutUseCase saveGameLayoutUseCase(Ref ref) =>
    SaveGameLayoutUseCase(repository: ref.read(gameLayoutRepositoryProvider));

/// This device's choice of game screen layout.
///
/// Synchronous state with an asynchronous load behind it, as the watch hub's
/// tweaks: the page needs a layout on its first frame, and the stored one
/// arrives a tick later. A change applies at once and is written behind it.
@Riverpod(keepAlive: true)
class GameLayoutController extends _$GameLayoutController {
  @override
  CompactGameLayout build() {
    ref
        .read(getGameLayoutUseCaseProvider)
        .call()
        .then((stored) => state = stored)
        .ignore();

    return .auto;
  }

  void set(CompactGameLayout layout) {
    state = layout;

    ref.read(saveGameLayoutUseCaseProvider).call(layout).ignore();
  }
}

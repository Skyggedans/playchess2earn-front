import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';

class MergeLobbyUpdateUseCase {
  const MergeLobbyUpdateUseCase();

  /// Returns merged [Lobby] if the [update] either fits an empty slot on the
  /// current page or replaces an existing game on it. Returns `null` when the
  /// page is full and the update does not match any existing game.
  Lobby? call({
    required Lobby previous,
    required Game update,
    required int pageSize,
  }) {
    if (previous.page.content.length < pageSize) {
      return previous.copyWith(
        page: previous.page.copyWith(
          content: [...previous.page.content, update].lock,
        ),
      );
    }

    final retained = previous.page.content.retainWhere(
      (game) => game.id != update.id,
    );

    if (retained.length == previous.page.content.length) {
      return null;
    }

    return previous.copyWith(
      page: previous.page.copyWith(content: [...retained, update].lock),
    );
  }
}

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';

class MergeLobbyUpdateUseCase {
  const MergeLobbyUpdateUseCase();

  /// Returns merged [Lobby] if the [update] either fits an empty slot on the
  /// current page or replaces an existing game on it. Returns `null` when the
  /// page is full and the update does not match any existing game, and when the
  /// update does not answer the active [filter].
  ///
  /// The filter check is what keeps the two paths honest. The page came back
  /// from a filtered query, but `/topic/lobby` is the unfiltered firehose — so
  /// without it a Chess960 game appears on a board the viewer filtered to
  /// Classic, and only a refetch takes it away again.
  Lobby? call({
    required Lobby previous,
    required Game update,
    required int pageSize,
    LobbyFilter? filter,
  }) {
    if (filter != null && !_matches(update, filter)) {
      return null;
    }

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

  /// The client's reading of the same questions the server answered.
  ///
  /// Kept deliberately narrow: it decides whether a realtime frame belongs on a
  /// page the server already selected, so it only has to agree with the server
  /// about this one game — not reproduce the query.
  bool _matches(Game game, LobbyFilter filter) {
    if (filter.variant != null && game.variant != filter.variant) {
      return false;
    }

    if (filter.time != null && game.time != filter.time) {
      return false;
    }

    if (filter.timeIncrement != null &&
        game.timeIncrement != filter.timeIncrement) {
      return false;
    }

    if (filter.isRecordable != null && game.recordable != filter.isRecordable) {
      return false;
    }

    final speed = filter.speed;

    if (speed != null &&
        GameSpeedClass.fromTimeControl(
              game.time.inMinutes,
              game.timeIncrement.inSeconds,
            ) !=
            speed) {
      return false;
    }

    return true;
  }
}

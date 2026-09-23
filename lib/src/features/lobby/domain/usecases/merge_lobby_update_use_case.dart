import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';

class MergeLobbyUpdateUseCase {
  const MergeLobbyUpdateUseCase();

  /// Returns the page with [update] applied, or `null` when it changes
  /// nothing on it.
  ///
  /// The backend broadcasts a game on every transition — posted, joined,
  /// withdrawn — and the filtered topic says "posted" again for each viewer
  /// whose filter it matches, so one game arrives here several times:
  ///
  /// - A game that has left the waiting list (joined or withdrawn) leaves the
  ///   page, whatever the filter; it stayed as a Join button nobody could use.
  /// - A game already on the page is replaced where it stands. It used to be
  ///   appended again whenever the page had room, which in a lobby of fewer
  ///   than a page of games — every lobby so far — drew the same row twice.
  /// - A new game joins the end of the page if it answers the active [filter]
  ///   and there is room; a full page leaves it to the next refetch.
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
    final page = previous.page;
    final index = page.content.indexWhere((game) => game.id == update.id);
    final hasLeftTheList =
        update.status == .accepted || update.status == .canceled;

    if (hasLeftTheList) {
      if (index < 0) return null;

      return previous.copyWith(
        page: page.copyWith(
          content: page.content.removeAt(index),
          totalElements: page.totalElements > 0 ? page.totalElements - 1 : 0,
        ),
      );
    }

    if (filter != null && !_matches(update, filter)) {
      return null;
    }

    if (index >= 0) {
      return previous.copyWith(
        page: page.copyWith(content: page.content.replace(index, update)),
      );
    }

    if (page.content.length >= pageSize) {
      return null;
    }

    return previous.copyWith(
      page: page.copyWith(
        content: page.content.add(update),
        totalElements: page.totalElements + 1,
      ),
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

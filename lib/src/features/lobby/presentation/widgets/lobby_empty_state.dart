import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// What the lobby shows when it has no rows to draw, in either layout.
///
/// The two reasons are not the same message: an empty waiting list is a nudge
/// to post a game, while an empty filter is the viewer's own doing and needs a
/// way back. The wide table used to render neither — just a bare header — so
/// both layouts route through this one widget.
class LobbyEmptyState extends StatelessWidget {
  const LobbyEmptyState({
    super.key,
    required this._onClearFilter,
    this._onlineCount,
    this._onCreateGame,
  });

  /// Null when the waiting list itself is empty; otherwise clears the filter
  /// that hid every row.
  final VoidCallback? _onClearFilter;

  /// How many other players are online, when the host knows — the server
  /// leaves the viewer out of it (EG-802). Said under an empty waiting list
  /// only, and only when it counts somebody: "nobody is waiting" otherwise
  /// reads as "nobody is here", and the people who are here are the reason to
  /// post a game.
  final int? _onlineCount;

  /// Takes the viewer to the create-game form, when the host has one to take
  /// them to. Offered under an empty waiting list only.
  final VoidCallback? _onCreateGame;

  @override
  Widget build(BuildContext context) {
    final board = context.t.lobby.board;
    final onClearFilter = _onClearFilter;
    final onCreateGame = _onCreateGame;
    final isFiltered = onClearFilter != null;
    final online = _onlineCount ?? 0;

    return EmptyState(
      title: isFiltered ? board.noMatch : board.noGames,
      subtitle: isFiltered ? board.noMatchHint : board.noGamesHint,
      icon: isFiltered ? Icons.filter_alt_off_outlined : null,
      // `design/home-lobby.jsx:215` marks the empty lobby with a pawn. An
      // hourglass tells the viewer to wait, and this state exists to say the
      // opposite: post a game and be first in line. The filter state keeps an
      // icon of its own, which names the control to reach for.
      badge: isFiltered
          ? null
          : const Opacity(opacity: .5, child: PieceMark(role: .pawn, size: 48)),
      // `design/errors-system.jsx:115`: the quiet lobby's way out is gold, and
      // it is the form itself rather than a sentence pointing at it.
      action: switch ((isFiltered, onCreateGame)) {
        (true, _) => GhostButton(
          onPressed: onClearFilter,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(board.clearFilter),
        ),
        (false, final create?) => GoldButton(
          onPressed: create,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(board.createGame),
        ),
        _ => null,
      },
      footnote: !isFiltered && online > 0
          ? board.playersOnline(
              n: online,
              count: NumberFormat.decimalPattern().format(online),
            )
          : null,
    );
  }
}

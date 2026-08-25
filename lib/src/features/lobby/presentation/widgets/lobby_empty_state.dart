import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';

/// What the lobby shows when it has no rows to draw, in either layout.
///
/// The two reasons are not the same message: an empty waiting list is a nudge
/// to post a game, while an empty filter is the viewer's own doing and needs a
/// way back. The wide table used to render neither — just a bare header — so
/// both layouts route through this one widget.
class LobbyEmptyState extends StatelessWidget {
  const LobbyEmptyState({super.key, required this._onClearFilter});

  /// Null when the waiting list itself is empty; otherwise clears the filter
  /// that hid every row.
  final VoidCallback? _onClearFilter;

  @override
  Widget build(BuildContext context) {
    final board = context.t.lobby.board;
    final onClearFilter = _onClearFilter;
    final isFiltered = onClearFilter != null;

    return EmptyState(
      title: isFiltered ? board.noMatch : board.noGames,
      subtitle: isFiltered ? board.noMatchHint : board.noGamesHint,
      icon: isFiltered
          ? Icons.filter_alt_off_outlined
          : Icons.hourglass_empty_rounded,
      action: isFiltered
          ? GhostButton(
              onPressed: onClearFilter,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Text(board.clearFilter),
            )
          : null,
    );
  }
}

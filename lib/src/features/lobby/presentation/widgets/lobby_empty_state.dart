import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisSize: .min,
        children: [
          Icon(
            onClearFilter == null
                ? Icons.hourglass_empty_rounded
                : Icons.filter_alt_off_outlined,
            size: 28,
            color: Palette.inkFaint,
          ),
          const SizedBox(height: 12),
          Text(
            onClearFilter == null ? board.noGames : board.noMatch,
            textAlign: TextAlign.center,
            style: AppText.bodyStrong,
          ),
          const SizedBox(height: 6),
          Text(
            onClearFilter == null ? board.noGamesHint : board.noMatchHint,
            textAlign: TextAlign.center,
            style: AppText.caption,
          ),
          if (onClearFilter != null) ...[
            const SizedBox(height: 14),
            GhostButton(
              onPressed: onClearFilter,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Text(board.clearFilter),
            ),
          ],
        ],
      ),
    );
  }
}

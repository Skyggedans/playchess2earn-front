import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// `t2chtabs` — the arena rail's channel strip: the whole tournament, or one of
/// the top boards.
///
/// Shown only while the arena is live, because "Board 1" means nothing before
/// the first pairing and nothing after the last one.
class ChatChannelTabs extends StatelessWidget {
  const ChatChannelTabs({
    super.key,
    required this._boards,
    required this._selected,
    required this._onSelect,
    this._arenaOnline = 0,
  });

  /// Boards currently in play, in order, each with how many people are on it.
  /// Empty renders nothing.
  final List<({int number, int watchers})> _boards;

  /// People with the arena-wide room open, for the "All" tab.
  final int _arenaOnline;

  /// The selected board, or null for the arena-wide room.
  final int? _selected;

  final ValueChanged<int?> _onSelect;

  @override
  Widget build(BuildContext context) {
    if (_boards.isEmpty) return const SizedBox.shrink();

    final l10n = context.t.tournaments.chat;

    return SingleChildScrollView(
      scrollDirection: .horizontal,
      child: Row(
        children: [
          _ChannelTab(
            label: l10n.all,
            count: _arenaOnline,
            isSelected: _selected == null,
            onTap: () => _onSelect(null),
          ),
          for (final board in _boards)
            _ChannelTab(
              label: l10n.board(n: board.number),
              // A board's channel is watched by the people on that board, which
              // is a different number from the arena's — so each tab carries
              // its own rather than repeating the room total.
              count: board.watchers,
              isSelected: _selected == board.number,
              onTap: () => _onSelect(board.number),
            ),
        ],
      ),
    );
  }
}

class _ChannelTab extends StatelessWidget {
  const _ChannelTab({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final String label;

  /// Drawn only when somebody is there — a grey zero on every tab is noise.
  final int count;

  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: .opaque,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                width: 2,
                color: isSelected ? Palette.yellow : Colors.transparent,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              Text(
                label,
                style: isSelected
                    ? AppText.captionStrong.copyWith(color: Palette.yellow)
                    : AppText.caption,
              ),
              if (count > 0) ...[
                const SizedBox(width: 5),
                Text('$count', style: AppText.badge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

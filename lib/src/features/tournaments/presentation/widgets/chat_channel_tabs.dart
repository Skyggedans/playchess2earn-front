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
    required this._boardNumbers,
    required this._selected,
    required this._onSelect,
  });

  /// Board numbers currently in play, in order. Empty renders nothing.
  final List<int> _boardNumbers;

  /// The selected board, or null for the arena-wide room.
  final int? _selected;

  final ValueChanged<int?> _onSelect;

  @override
  Widget build(BuildContext context) {
    if (_boardNumbers.isEmpty) return const SizedBox.shrink();

    final l10n = context.t.tournaments.chat;

    return SingleChildScrollView(
      scrollDirection: .horizontal,
      child: Row(
        children: [
          _ChannelTab(
            label: l10n.all,
            isSelected: _selected == null,
            onTap: () => _onSelect(null),
          ),
          for (final number in _boardNumbers)
            _ChannelTab(
              label: l10n.board(n: number),
              isSelected: _selected == number,
              onTap: () => _onSelect(number),
            ),
        ],
      ),
    );
  }
}

class _ChannelTab extends StatelessWidget {
  const _ChannelTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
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
          child: Text(
            label,
            style: isSelected
                ? AppText.captionStrong.copyWith(color: Palette.yellow)
                : AppText.caption,
          ),
        ),
      ),
    );
  }
}

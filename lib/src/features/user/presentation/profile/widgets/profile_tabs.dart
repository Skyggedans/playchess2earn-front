import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// One entry in the profile tab bar.
typedef ProfileTab = ({String key, String label, String? count});

/// The horizontally-scrollable profile tab bar (`.pf-tabs`): a gold underline
/// marks the active tab and each tab may carry a count pill.
class ProfileTabs extends StatelessWidget {
  const ProfileTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelect,
  });

  final List<ProfileTab> tabs;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: SingleChildScrollView(
        scrollDirection: .horizontal,
        child: Row(
          children: [
            for (final tab in tabs)
              _Tab(
                tab: tab,
                isSelected: tab.key == selected,
                onTap: () => onSelect(tab.key),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.tab,
    required this.isSelected,
    required this.onTap,
  });

  final ProfileTab tab;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? Palette.yellow : Palette.inkDim;

    return GestureDetector(
      onTap: onTap,
      behavior: .opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 13, 18, 13),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? Palette.yellow : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            Text(
              tab.label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            if (tab.count != null) ...[
              const SizedBox(width: 7),
              _CountPill(count: tab.count!, isSelected: isSelected),
            ],
          ],
        ),
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count, required this.isSelected});

  final String count;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: isSelected ? Palette.yellowFill16 : Palette.navy3,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        count,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: isSelected ? Palette.yellow : Palette.inkDim,
        ),
      ),
    );
  }
}

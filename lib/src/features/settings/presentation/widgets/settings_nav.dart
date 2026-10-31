import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/presentation/settings_section.dart';

/// The section navigation (mockup `.st-nav`): a vertical sidebar card on wide
/// layouts, a horizontally scrolling strip on compact ones.
class SettingsNav extends StatelessWidget {
  const SettingsNav({
    super.key,
    required this.selected,
    required this.onSelect,
    this.isCompact = false,
  });

  final SettingsSection selected;
  final ValueChanged<SettingsSection> onSelect;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final items = SettingsSection.values
        .map(
          (section) => _NavItem(
            section: section,
            isSelected: section == selected,
            isCompact: isCompact,
            onTap: () => onSelect(section),
          ),
        )
        .toList();

    final content = isCompact
        ? SingleChildScrollView(
            scrollDirection: .horizontal,
            child: Row(spacing: 2, children: items),
          )
        : Column(crossAxisAlignment: .stretch, spacing: 2, children: items);

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: content,
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.section,
    required this.isSelected,
    required this.isCompact,
    required this.onTap,
  });

  final SettingsSection section;
  final bool isSelected;
  final bool isCompact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = section.isDanger
        ? Palette.red
        : isSelected
        ? Palette.yellow
        : Palette.inkDim;

    return GestureDetector(
      key: E2eKeys.settingsNav(section.slug),
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Palette.yellowFill14 : null,
            borderRadius: AppRadii.brSm,
          ),
          child: Row(
            mainAxisSize: isCompact ? .min : .max,
            children: [
              Icon(section.icon, size: 16, color: color),
              const SizedBox(width: 10),
              Text(
                section.label(context),
                style: AppText.bodyStrong.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

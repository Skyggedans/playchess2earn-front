import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/demos/demo_frame.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/demos/find_game_demo.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/demos/solve_puzzle_demo.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/demos/watch_live_demo.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "See how it plays — no sign-up, no money." A tabbed stand with three live
/// demos: real live boards for find/watch, a real puzzle from the public demo
/// endpoint.
///
/// Only the selected demo is built, so a tab that holds a subscription drops it
/// on the way out.
class DemosBlock extends HookWidget {
  const DemosBlock({super.key, required this._onOpenWatch});

  final VoidCallback _onOpenWatch;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.demos;
    final tab = useState<int>(0);

    return LandingSection(
      deep: true,
      maxWidth: landingWideMaxWidth,
      child: Column(
        children: [
          SectionHead(
            eyebrow: t.eyebrow,
            title: [TextSpan(text: t.title)],
            lede: t.lede,
            centered: true,
          ),
          const SizedBox(height: 34),
          _Tabs(
            index: tab.value,
            labels: [t.tabFind, t.tabWatch, t.tabPuzzle],
            icons: _tabIcons,
            onChanged: (i) => tab.value = i,
          ),
          const SizedBox(height: 18),
          DemoFrame(
            title: switch (tab.value) {
              1 => t.watchTitle,
              2 => t.puzzleTitle,
              _ => t.findTitle,
            },
            subtitle: switch (tab.value) {
              1 => t.watchSubtitle,
              2 => t.puzzleSubtitle,
              _ => t.findSubtitle,
            },
            badge: t.badge,
            child: switch (tab.value) {
              1 => WatchLiveDemo(onOpenWatch: _onOpenWatch),
              2 => const SolvePuzzleDemo(),
              _ => const FindGameDemo(),
            },
          ),
        ],
      ),
    );
  }
}

/// One glyph per demo, in the stand's order: scan the feed, watch a board,
/// solve a position.
const List<IconData> _tabIcons = [
  Icons.search,
  Icons.grid_view_rounded,
  Icons.bolt,
];

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this._index,
    required this._labels,
    required this._icons,
    required this._onChanged,
  });

  final int _index;
  final List<String> _labels;
  final List<IconData> _icons;
  final ValueChanged<int> _onChanged;

  @override
  Widget build(BuildContext context) {
    // Three labels plus three glyphs do not fit a phone, and the strip is a
    // min-width Row with nothing to give. The mockup drops the labels at the
    // same point; the glyph keeps the tab tappable and Semantics keeps it
    // announced.
    return AdaptiveArea(
      at: Breakpoints.phone,
      narrow: (_) => _TabStrip(
        index: _index,
        labels: _labels,
        icons: _icons,
        onChanged: _onChanged,
        hasLabels: false,
      ),
      wide: (_) => _TabStrip(
        index: _index,
        labels: _labels,
        icons: _icons,
        onChanged: _onChanged,
        hasLabels: true,
      ),
    );
  }
}

class _TabStrip extends StatelessWidget {
  const _TabStrip({
    required this._index,
    required this._labels,
    required this._icons,
    required this._onChanged,
    required this._hasLabels,
  });

  final int _index;
  final List<String> _labels;
  final List<IconData> _icons;
  final ValueChanged<int> _onChanged;
  final bool _hasLabels;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          for (final (index, label) in _labels.indexed)
            _Tab(
              label: label,
              icon: _icons[index],
              isSelected: _index == index,
              hasLabel: _hasLabels,
              onTap: () => _onChanged(index),
            ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this._label,
    required this._icon,
    required this._isSelected,
    required this._hasLabel,
    required this._onTap,
  });

  final String _label;
  final IconData _icon;
  final bool _isSelected;
  final bool _hasLabel;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: _isSelected,
      label: _label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: _onTap,
          behavior: .opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(
              horizontal: _hasLabel ? 18 : 14,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: _isSelected ? Palette.yellowFill16 : null,
              borderRadius: const BorderRadius.all(Radius.circular(999)),
            ),
            child: Row(
              mainAxisSize: .min,
              children: [
                // Gold on every tab, as the mockup has it: the glyph says what
                // the tab is, the label colour says which one you are on.
                Icon(_icon, size: 17, color: Palette.yellow),
                if (_hasLabel) ...[
                  const SizedBox(width: 9),
                  Text(
                    _label,
                    style: AppText.label.copyWith(
                      fontSize: 13,
                      color: _isSelected ? Palette.yellow : Palette.inkDim,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

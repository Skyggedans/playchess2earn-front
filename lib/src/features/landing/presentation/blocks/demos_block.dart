import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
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

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this._index,
    required this._labels,
    required this._onChanged,
  });

  final int _index;
  final List<String> _labels;
  final ValueChanged<int> _onChanged;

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
            GestureDetector(
              onTap: () => _onChanged(index),
              behavior: .opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _index == index ? Palette.yellowFill16 : null,
                  borderRadius: const BorderRadius.all(Radius.circular(999)),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _index == index ? Palette.yellow : Palette.inkDim,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

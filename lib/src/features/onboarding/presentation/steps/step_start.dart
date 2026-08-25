import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/widgets/onb_step_header.dart';

/// Step 4 — three equal first actions (two free, one paid) plus an "explore on
/// my own" exit. Each exit finishes onboarding, then routes (mockup `StepStart`).
class StepStart extends StatelessWidget {
  const StepStart({
    super.key,
    required this.onPuzzle,
    required this.onFreeGame,
    required this.onDeposit,
    required this.onExplore,
    required this.isBusy,
  });

  final VoidCallback onPuzzle;
  final VoidCallback onFreeGame;
  final VoidCallback onDeposit;
  final VoidCallback onExplore;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.start;

    final cards = [
      _StartCard(
        icon: Icons.grid_view_rounded,
        title: t.puzzleTitle,
        desc: t.puzzleDesc,
        onTap: isBusy ? null : onPuzzle,
      ),
      _StartCard(
        icon: Icons.sports_esports_outlined,
        title: t.freeGameTitle,
        desc: t.freeGameDesc,
        onTap: isBusy ? null : onFreeGame,
      ),
      _StartCard(
        icon: Icons.account_balance_wallet_outlined,
        title: t.depositTitle,
        desc: t.depositDesc,
        onTap: isBusy ? null : onDeposit,
      ),
    ];

    return Column(
      children: [
        OnbStepHeader(title: t.title, subtitle: t.subtitle),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = !constraints.isNarrowerThan(Breakpoints.smallPhone);

            if (isWide) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: .stretch,
                  children: [
                    for (final (i, card) in cards.indexed)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: i == 0 ? 0 : 14),
                          child: card,
                        ),
                      ),
                  ],
                ),
              );
            }

            return Column(
              children: [
                for (final (i, card) in cards.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
                    child: card,
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Text(
          t.note,
          textAlign: .center,
          style: AppText.captionFaint.copyWith(fontSize: 12.5),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: isBusy ? null : onExplore,
          child: Text(
            t.explore,
            style: AppText.captionMedium.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _StartCard extends HookWidget {
  const _StartCard({
    required this.icon,
    required this.title,
    required this.desc,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String desc;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isHovered = useState(false);

    return MouseRegion(
      cursor: onTap == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => isHovered.value = true,
      onExit: (_) => isHovered.value = false,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: Matrix4.translationValues(0, isHovered.value ? -2 : 0, 0),
          padding: const EdgeInsets.fromLTRB(18, 26, 18, 22),
          decoration: BoxDecoration(
            color: isHovered.value ? Palette.navy3 : Palette.navy2,
            borderRadius: AppRadii.brXl,
            border: Border.all(
              color: isHovered.value ? Palette.yellow : Palette.line,
            ),
            boxShadow: isHovered.value ? primaryShadow : null,
          ),
          child: Column(
            crossAxisAlignment: .center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Palette.yellowFill08,
                  borderRadius: const BorderRadius.all(Radius.circular(15)),
                  border: Border.all(color: Palette.lineStrong),
                ),
                child: Icon(icon, size: 24, color: Palette.yellow),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: .center,
                style: AppText.bodyStrong.copyWith(fontSize: 15.5),
              ),
              const SizedBox(height: 6),
              Text(
                desc,
                textAlign: .center,
                style: AppText.caption.copyWith(fontSize: 12.5, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

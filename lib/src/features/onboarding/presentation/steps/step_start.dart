import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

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
        icon: Icons.grid_view_outlined,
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
      crossAxisAlignment: .start,
      children: [
        Text(t.title, style: AppText.h3),
        const SizedBox(height: 8),
        Text(t.subtitle, style: AppText.bodyDim),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 560;

            if (isWide) {
              return Row(
                crossAxisAlignment: .start,
                children: cards
                    .map(
                      (card) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: card,
                        ),
                      ),
                    )
                    .toList(),
              );
            }

            return Column(
              children: cards
                  .map(
                    (card) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: card,
                    ),
                  )
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 16),
        Text(t.note, style: AppText.captionFaint),
        const SizedBox(height: 12),
        Align(
          alignment: .centerLeft,
          child: TextButton(
            onPressed: isBusy ? null : onExplore,
            child: Text(t.explore, style: AppText.captionMedium),
          ),
        ),
      ],
    );
  }
}

class _StartCard extends StatelessWidget {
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
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.brMd,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: Palette.line),
        ),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Icon(icon, size: 24, color: Palette.yellow),
            const SizedBox(height: 10),
            Text(title, style: AppText.bodyStrong),
            const SizedBox(height: 4),
            Text(desc, style: AppText.caption),
          ],
        ),
      ),
    );
  }
}

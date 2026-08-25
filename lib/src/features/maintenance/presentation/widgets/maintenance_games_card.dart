import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/maintenance/domain/entities/maintenance_status.dart';
import 'package:playchess2earn/src/features/maintenance/presentation/widgets/paused_game_card.dart';

/// "What happens to active games" (design `.maint-games`) — the three promises,
/// and the viewer's own frozen board underneath them when there is one.
class MaintenanceGamesCard extends StatelessWidget {
  const MaintenanceGamesCard({super.key, this.pausedGame});

  final MaintenancePausedGame? pausedGame;

  @override
  Widget build(BuildContext context) {
    final t = context.t.maintenance.games;
    final game = pausedGame;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(
            t.title.toUpperCase(),
            style: AppText.label.copyWith(fontSize: 12, letterSpacing: 1.2),
          ),
          const SizedBox(height: 6),
          _Promise(title: t.pausedTitle, body: t.pausedBody),
          _Promise(title: t.resumesTitle, body: t.resumesBody),
          // The last one carries no divider: the guarantee is the end of the
          // list, and a rule under it would read as a fourth item withheld.
          _Promise(
            title: t.guaranteeTitle,
            body: t.guaranteeBody,
            hasDivider: false,
          ),
          if (game != null) ...[
            const SizedBox(height: 14),
            PausedGameCard(game: game),
          ],
        ],
      ),
    );
  }
}

/// One line of the list: a bold claim, then what it means.
class _Promise extends StatelessWidget {
  const _Promise({
    required this.title,
    required this.body,
    this.hasDivider = true,
  });

  final String title;
  final String body;
  final bool hasDivider;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: hasDivider
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: Palette.line)),
            )
          : null,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: title,
              style: AppText.bodyBold.copyWith(fontSize: 13.5, height: 1.5),
            ),
            TextSpan(text: ' $body'),
          ],
        ),
        style: AppText.bodyDim.copyWith(fontSize: 13.5, height: 1.5),
      ),
    );
  }
}

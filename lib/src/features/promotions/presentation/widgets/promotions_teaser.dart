import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/promotions/application/promotions_providers.dart';
import 'package:playchess2earn/src/features/promotions/presentation/widgets/promotion_bits.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';

/// The lobby's small promotion card (EG-815): the first live campaign, its
/// time left and — signed in — the player's game count and pawns, with a way
/// to its page. Nothing at all while no campaign is live, or before the back
/// has the engine.
class PromotionsTeaser extends ConsumerWidget {
  const PromotionsTeaser({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaigns = ref.watch(livePromotionsProvider).value ?? const [];

    if (campaigns.isEmpty) return const SizedBox.shrink();

    final t = context.t.promotions;
    final campaign = campaigns.first;
    final progress = campaign.progress;
    final route = PromotionRoute(campaign.id);

    final pawn = ref
        .watch(boardAppearanceProvider)
        .pieceAssets[dc.PieceKind.whitePawn]!;

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Container(
        key: E2eKeys.promotionsTeaser,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brLg,
          border: Border.all(color: Palette.lineStrong),
        ),
        child: Row(
          crossAxisAlignment: .start,
          spacing: 14,
          children: [
            Image(image: pawn, width: 40, height: 40),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 4,
                children: [
                  Text(
                    t.teaser.eyebrow.toUpperCase(),
                    style: AppText.caption.copyWith(
                      color: Palette.yellow,
                      letterSpacing: 1.1,
                      fontWeight: .w700,
                    ),
                  ),
                  Text(
                    campaign.name,
                    style: AppText.bodyBold,
                    maxLines: 2,
                    overflow: .ellipsis,
                  ),
                  PeriodCountdown(
                    startsAt: campaign.startsAt,
                    endsAt: campaign.endsAt,
                  ),
                  if (progress != null)
                    Text(
                      '${t.progress.games(counted: progress.counted, total: progress.requiredGames)}'
                      ' · ${t.progress.pawnsAvailable(n: progress.pawnsAvailable)}',
                      style: AppText.caption.copyWith(color: Palette.inkDim),
                    ),
                  // Under the text rather than beside it, so a long label in
                  // any language has the card's whole width.
                  const SizedBox(height: 6),
                  GhostButton(
                    onPressed: () => route.go(context),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    child: Text(t.teaser.cta),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

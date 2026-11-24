import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/promotions/application/promotions_providers.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/presentation/widgets/promotion_bits.dart';

/// `/promotions` (EG-815): the live campaigns, each with its art, its name,
/// the time left and — for a signed-in player — where they stand. Public; a
/// guest is asked to sign in where the progress would be.
class PromotionsPage extends ConsumerWidget {
  const PromotionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.promotions;
    final live = ref.watch(livePromotionsProvider);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 18,
            children: [
              Text(t.title, style: AppText.h2),
              Text(t.subtitle, style: AppText.bodyDim),
              switch (live) {
                AsyncValue(:final value?) when value.isEmpty => EmptyState(
                  key: const ValueKey('promotions-empty'),
                  icon: Icons.emoji_events_outlined,
                  title: t.empty.title,
                  subtitle: t.empty.subtitle,
                ),
                AsyncValue(:final value?) => AdaptiveColumns(
                  key: const ValueKey('promotions-list'),
                  minItemWidth: 320,
                  maxColumns: 3,
                  spacing: 18,
                  runSpacing: 18,
                  children: [
                    for (final campaign in value)
                      PromotionCard(campaign: campaign),
                  ],
                ),
                _ => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: PfSpinner()),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

/// One live campaign on the list.
class PromotionCard extends StatelessWidget {
  const PromotionCard({super.key, required this._campaign});

  final PromotionSummary _campaign;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions;
    final route = PromotionRoute(_campaign.id);
    final progress = _campaign.progress;

    return Material(
      key: E2eKeys.promotionCard(_campaign.id),
      color: Palette.navy2,
      clipBehavior: .antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.brLg,
        side: const BorderSide(color: Palette.line),
      ),
      child: InkWell(
        onTap: () => route.go(context),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            PromotionArt(url: _campaign.artUrl),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: 10,
                children: [
                  Text(_campaign.name, style: AppText.h3),
                  PeriodCountdown(
                    startsAt: _campaign.startsAt,
                    endsAt: _campaign.endsAt,
                  ),
                  if (_campaign.description.isNotEmpty)
                    Text(
                      _campaign.description,
                      maxLines: 3,
                      overflow: .ellipsis,
                      style: AppText.caption.copyWith(color: Palette.inkDim),
                    ),
                  if (progress != null)
                    PromotionProgressPanel(progress: progress)
                  else
                    PromotionGuestPanel(from: route.location),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: GoldButton(
                      onPressed: () => route.go(context),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 9,
                      ),
                      child: Text(t.open),
                    ),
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

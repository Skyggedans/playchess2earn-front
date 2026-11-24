import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/promotions/application/promotions_providers.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/presentation/blocks/pawn_promotion_block.dart';
import 'package:playchess2earn/src/features/promotions/presentation/blocks/promotion_info_blocks.dart';
import 'package:playchess2earn/src/features/promotions/presentation/widgets/promotion_bits.dart';

/// `/promotions/:id` (EG-815): one campaign — its art and period, where the
/// player stands, the Pawn Promotion board, the published odds, the recent
/// winners and the rules. A campaign that is not published (or a server
/// without the engine yet) reads as not available, not as an error.
class PromotionPage extends ConsumerWidget {
  const PromotionPage({super.key, required this._campaignId});

  final int _campaignId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.promotions;
    final detail = ref.watch(promotionDetailProvider(_campaignId));

    final body = switch (detail) {
      // Kept on screen while a finished attempt refreshes the progress.
      AsyncValue(:final value?) => _Content(detail: value),
      AsyncError(:final error)
          when error is PromotionException && error.refusal == .notFound =>
        EmptyState(
          key: const ValueKey('promotion-not-found'),
          icon: Icons.emoji_events_outlined,
          title: t.notFound,
        ),
      AsyncError() => PfError(
        t.loadFailed,
        retryLabel: t.retry,
        onRetry: () => ref.invalidate(promotionDetailProvider(_campaignId)),
      ),
      _ => const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: PfSpinner()),
      ),
    };

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(child: PageContent(child: body)),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this._detail});

  final PromotionDetail _detail;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions;
    final progress = _detail.progress;

    final header = Column(
      crossAxisAlignment: .stretch,
      spacing: 10,
      children: [
        ClipRRect(
          borderRadius: AppRadii.brLg,
          child: PromotionArt(url: _detail.artUrl, height: 160),
        ),
        Text(_detail.name, style: AppText.h2),
        PeriodCountdown(startsAt: _detail.startsAt, endsAt: _detail.endsAt),
      ],
    );

    final standing = PfCard(
      title: t.progress.title,
      child: progress == null
          ? PromotionGuestPanel(from: PromotionRoute(_detail.id).location)
          : PromotionProgressPanel(progress: progress),
    );

    final play = PawnPromotionBlock(detail: _detail);
    final odds = PromotionOddsBlock(detail: _detail);
    final winners = PromotionWinnersBlock(winners: _detail.winners);
    final rules = PromotionRulesBlock(detail: _detail);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 900) {
          return Column(
            crossAxisAlignment: .stretch,
            spacing: 18,
            children: [header, standing, play, odds, winners, rules],
          );
        }

        return Column(
          crossAxisAlignment: .stretch,
          spacing: 18,
          children: [
            header,
            Row(
              crossAxisAlignment: .start,
              spacing: 18,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: .stretch,
                    spacing: 18,
                    children: [standing, play, rules],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: .stretch,
                    spacing: 18,
                    children: [odds, winners],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/network/api/not_found.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_budget_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_campaigns_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_consents_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_kit_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_members_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_reach_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_statement_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';

/// A brand's own dashboard.
class BrandPage extends ConsumerWidget {
  const BrandPage({super.key, required this.slug, this.focus});

  final String slug;

  /// A part of the page to bring into view (`team`).
  final String? focus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(brandProvider(slug));

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          top: 28,
          maxWidth: 900,
          child: brand.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            // An unknown slug already SAID "not found" — in a bare line of
            // text, on a page that otherwise looks broken. It is the same
            // dead link every other one is, so it gets the same screen.
            error: (error, _) => isNotFoundError(error)
                ? const NotFoundPage()
                : Text(context.t.sponsor.page.notFoundTitle, style: AppText.h3),
            data: (data) => _Body(brand: data, focus: focus),
          ),
        ),
      ),
    );
  }
}

/// How long the team block keeps its edge after a link brought the owner here.
const _highlightFor = Duration(seconds: 3);

class _Body extends HookConsumerWidget {
  const _Body({required this.brand, required this.focus});

  final Brand brand;
  final String? focus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand;
    final budget = ref.watch(brandBudgetProvider(brand.slug));
    final dashboard = ref.watch(brandDashboardProvider(brand.slug));
    final hint = statusHint(context, brand.status);

    final teamKey = useMemoized(GlobalKey.new);
    final isTeamFocus = focus == 'team';
    final isHighlighted = useState(isTeamFocus);

    // Scrolled to once the money and reach cards above it have taken their
    // height, or the team block would slide away from under the viewer.
    useEffect(() {
      if (!isTeamFocus) return null;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = teamKey.currentContext;

        if (target != null && target.mounted) {
          Scrollable.ensureVisible(
            target,
            duration: const Duration(milliseconds: 300),
          );
        }
      });

      return null;
    }, [isTeamFocus, budget.isLoading, dashboard.isLoading]);

    useEffect(() {
      if (!isTeamFocus) return null;

      final timer = Timer(_highlightFor, () => isHighlighted.value = false);

      return timer.cancel;
    }, [isTeamFocus]);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          children: [
            BrandLogo(
              name: brand.name,
              logoUrl: brand.logoUrl,
              accent: brand.accent,
              size: 56,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(brand.name, style: AppText.h3),
                  const SizedBox(height: 2),
                  Text(brand.categoryLabel, style: AppText.captionFaint),
                ],
              ),
            ),
            Pill(
              foreground: statusTone(brand.status),
              child: Text(statusLabel(context, brand.status)),
            ),
          ],
        ),
        if (hint != null) ...[
          const SizedBox(height: 10),
          Text(hint, style: AppText.caption),
        ],
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (brand.status == .draft || brand.status == .rejected)
              GoldButton(
                onPressed: () async {
                  await ref.read(submitBrandForReviewUseCaseProvider)(
                    brand.slug,
                  );

                  ref.invalidate(brandProvider(brand.slug));
                },
                child: Text(t.submit),
              ),
            // Only offered once the brand can actually fund something.
            // Offering it earlier would walk the organizer to a wizard that
            // refuses them at the end.
            if (brand.canSpend)
              GoldButton(
                onPressed: () => BrandLaunchRoute(brand.slug).go(context),
                child: Text(t.launch),
              ),
            if (brand.status.isPublicFacing)
              GhostButton(
                onPressed: () => SponsorRoute(brand.slug).go(context),
                child: Text(t.viewPublicPage),
              ),
          ],
        ),
        const SizedBox(height: 20),
        budget.when(
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
          data: (data) => Column(
            crossAxisAlignment: .stretch,
            children: [
              if (!data.isMoneyEnabled) ...[
                SurfaceCard(
                  padding: const EdgeInsets.all(16),
                  color: Palette.cautionFill12,
                  child: Text(t.moneyOff, style: AppText.caption),
                ),
                const SizedBox(height: 20),
              ],
              BrandBudgetBlock(budget: data),
            ],
          ),
        ),
        const SizedBox(height: 20),
        BrandCampaignsBlock(brand: brand),
        const SizedBox(height: 20),
        BrandStatementBlock(slug: brand.slug),
        const SizedBox(height: 20),
        dashboard.when(
          loading: () => const SizedBox.shrink(),
          // Nothing to say yet is better than an error box on a page whose
          // other half — the budget, the kit, the team — is perfectly fine.
          error: (_, _) => const SizedBox.shrink(),
          data: (data) => Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: BrandReachBlock(dashboard: data),
          ),
        ),
        BrandConsentsBlock(slug: brand.slug),
        BrandKitBlock(brand: brand),
        const SizedBox(height: 20),
        BrandMembersBlock(
          key: teamKey,
          brand: brand,
          isHighlighted: isHighlighted.value,
        ),
      ],
    );
  }
}

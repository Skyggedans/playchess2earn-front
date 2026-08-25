import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/packages_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/placements_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';
import 'package:url_launcher/url_launcher.dart';

/// The partnership pitch and the brand directory.
///
/// Public and indexed: this is the crawl path to every sponsor page, and the
/// destination of the "Sponsor slot open" prompt on an unsponsored tournament.
class SponsorsPage extends ConsumerWidget {
  const SponsorsPage({super.key});

  /// Where "Talk to us" goes. A mailto rather than a form, because the
  /// conversation it starts is a human one and there is nothing to collect
  /// that an e-mail does not already carry.
  static final Uri _contact = Uri.parse('mailto:partners@playchess2earn.com');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.directory;
    final packages = ref.watch(sponsorPackagesProvider);
    final directory = ref.watch(sponsorDirectoryProvider);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.contentSidePadding,
                28,
                AppLayout.contentSidePadding,
                AppLayout.contentBottomPadding,
              ),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  packages.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (tiers) => PackagesBlock(
                      packages: tiers,
                      // The only self-serve tier is a sponsored event, and
                      // buying it *is* creating one — there is no separate
                      // checkout to send anybody to.
                      onStart: (_) => const TournamentsRoute().go(context),
                      onTalk: () => launchUrl(_contact),
                    ),
                  ),
                  const SizedBox(height: 40),
                  const PlacementsBlock(),
                  const SizedBox(height: 40),
                  Text(t.title, style: AppText.h3),
                  const SizedBox(height: 8),
                  Text(t.subtitle, style: AppText.caption),
                  const SizedBox(height: 20),
                  directory.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (brands) => brands.isEmpty
                        ? EmptyState.line(t.empty, padding: EdgeInsets.zero)
                        : _Directory(brands: brands),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Directory extends StatelessWidget {
  const _Directory({required this.brands});

  final List<SponsorListing> brands;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: [
        for (final brand in brands)
          InkWell(
            onTap: () => SponsorRoute(brand.slug).go(context),
            child: SizedBox(
              width: 220,
              child: Row(
                children: [
                  BrandLogo(
                    name: brand.name,
                    logoUrl: brand.logoUrl,
                    accent: brand.accent,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      mainAxisSize: .min,
                      children: [
                        Text(
                          brand.name,
                          style: AppText.bodyBold,
                          maxLines: 1,
                          overflow: .ellipsis,
                        ),
                        Text(
                          brand.categoryLabel,
                          style: AppText.captionFaint,
                          maxLines: 1,
                          overflow: .ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

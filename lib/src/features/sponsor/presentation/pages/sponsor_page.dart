import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/network/api/not_found.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/breadcrumbs.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/skeleton_rows.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/become_sponsor_cta_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_company_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_events_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_hero_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_perk_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_person_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_recent_results_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_stats_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/featured_live_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_person_actions.dart';

/// A brand's public page — design variant A, "brand hero".
///
/// Public and unauthenticated on purpose: this is where a tournament header's
/// brand band leads, and it has to render for a signed-out visitor and be
/// crawlable. The authoritative `<head>` is the SSI fragment the backend
/// renders; this is what a browser draws once Flutter boots.
class SponsorPage extends HookConsumerWidget {
  const SponsorPage({super.key, required this.slug});

  final String slug;

  /// How often a page with a live arena on it reads itself again. A live row
  /// says how long its arena has left, and a page left open on a second screen
  /// should not keep promising a tournament that has already ended.
  static const Duration liveRefresh = Duration(minutes: 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.page;
    final page = ref.watch(sponsorPageProvider(slug));
    final hasLoaded = page.hasValue;
    final hasLiveRows = page.value?.live.isNotEmpty ?? false;

    // One open per visit, counted once the page has something to show. A
    // refresh keeps its value, so it never counts again; a retry that finally
    // loads does count, because that is when the visitor saw the page.
    useEffect(() {
      if (!hasLoaded) return null;

      unawaited(ref.read(recordSponsorPageOpenUseCaseProvider)(slug));
      ref.read(sponsorBeaconProvider).impression(slug, .sponsorPage);

      return null;
    }, [slug, hasLoaded]);

    useEffect(() {
      if (!hasLiveRows) return null;

      final timer = Timer.periodic(
        liveRefresh,
        (_) => ref.invalidate(sponsorPageProvider(slug)),
      );

      return timer.cancel;
    }, [slug, hasLiveRows]);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            // `skipError`: a refresh that fails keeps the page already on
            // screen. Only a first load with nothing to show reaches `error`.
            child: page.when(
              skipError: true,
              loading: () => const _PageSkeleton(),
              // The server answers 404 for a missing slug and for a brand that
              // is not public alike, so either is a dead link. Anything else
              // is a load that failed, and saying "no such sponsor" about a
              // dropped connection would be a lie.
              error: (error, _) => isNotFoundError(error)
                  ? const NotFoundPage()
                  : PfError(
                      t.loadFailed,
                      onRetry: () => ref.invalidate(sponsorPageProvider(slug)),
                    ),
              data: (data) => _Body(
                page: data,
                onPerkCopied: () => unawaited(
                  ref.read(recordSponsorPerkCopyUseCaseProvider)(slug),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.page, required this.onPerkCopied});

  final SponsorProfile page;
  final VoidCallback onPerkCopied;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.page;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width > Breakpoints.desktop;
    final isPhone = width <= Breakpoints.phone;
    final gutter = AppLayout.sidePaddingFor(width);
    final perk = page.perk;
    final person = page.person;
    final viewerId = ref.watch(currentUserProvider).value?.id;
    final myBrands = ref.watch(myBrandsProvider).value ?? const [];
    final entryPrice = ref.watch(sponsorEntryPriceProvider).value;

    final side = [
      BrandCompanyBlock(
        company: page.company,
        onWebsite: () =>
            ref.read(sponsorBeaconProvider).click(page.slug, .sponsorPage),
      ),
      if (person != null)
        _PersonBlock(
          person: person,
          slug: page.slug,
          viewerId: viewerId,
          myBrands: myBrands,
        ),
      if (perk != null)
        BrandPerkBlock(perk: perk, accent: page.accent, onCopied: onPerkCopied),
    ];

    void openEvent(SponsorEvent event) => TournamentRoute(event.id).go(context);

    final events = BrandEventsBlock(
      page: page,
      featuredId: page.live.firstOrNull?.id,
      onOpenEvent: openEvent,
    );

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(gutter, 18, gutter, 16),
          child: Breadcrumbs(
            items: [
              BreadcrumbItem(
                t.crumbTournaments,
                onTap: () => const TournamentsRoute().go(context),
              ),
              BreadcrumbItem(
                t.crumbSponsors,
                onTap: () => const SponsorsRoute().go(context),
              ),
              BreadcrumbItem(page.name),
            ],
          ),
        ),
        BrandHeroBlock(
          page: page,
          entryPrice: entryPrice,
          onBecomeSponsor: () => context.go('/sponsors'),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            gutter,
            22,
            gutter,
            AppLayout.contentBottomPadding,
          ),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              BrandStatsBlock(stats: page.stats, isBig: true),
              const SizedBox(height: 20),
              if (page.live.isNotEmpty) ...[
                FeaturedLiveBlock(
                  live: page.live,
                  slug: page.slug,
                  accent: page.accent,
                ),
                const SizedBox(height: 20),
              ],
              if (isWide)
                Row(
                  crossAxisAlignment: .start,
                  children: [
                    Expanded(flex: 155, child: events),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 100,
                      child: Column(
                        crossAxisAlignment: .stretch,
                        children: [
                          for (final block in side) ...[
                            block,
                            if (block != side.last) const SizedBox(height: 20),
                          ],
                        ],
                      ),
                    ),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    events,
                    for (final block in side) ...[
                      const SizedBox(height: 20),
                      block,
                    ],
                  ],
                ),
              if (page.past.isNotEmpty) ...[
                const SizedBox(height: 20),
                BrandRecentResultsBlock(
                  past: page.past,
                  onOpenEvent: openEvent,
                ),
              ],
              const SizedBox(height: 20),
              BecomeSponsorCtaBlock(
                entryPrice: entryPrice,
                onPressed: () => context.go('/sponsors'),
                variant: isPhone ? .column : .wide,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The page before its first read: the trail, the hero band, the numbers and
/// the event list as still shapes, the way the other pages wait (EG-751) — so
/// the page opens where it will be, instead of a spinner in the middle of a
/// screen the hero then fills from the top.
class _PageSkeleton extends StatelessWidget {
  const _PageSkeleton();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isPhone = width <= Breakpoints.phone;
    final gutter = AppLayout.sidePaddingFor(width);
    final logo = isPhone ? 64.0 : 88.0;

    return Column(
      key: const ValueKey('sponsor-page-skeleton'),
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(gutter, 22, gutter, 20),
          child: const Align(
            alignment: .centerLeft,
            child: SkeletonBone(width: 220, height: 11),
          ),
        ),
        // The hero band, in its own padding and the logo's size.
        ColoredBox(
          color: Palette.navy2,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 26),
            child: Row(
              crossAxisAlignment: .start,
              children: [
                SkeletonBone(width: logo, height: logo, isRound: true),
                SizedBox(width: isPhone ? 16 : 26),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    spacing: 12,
                    children: [
                      FractionallySizedBox(
                        widthFactor: 0.3,
                        child: SkeletonBone(height: 9),
                      ),
                      FractionallySizedBox(
                        widthFactor: 0.6,
                        child: SkeletonBone(height: 28),
                      ),
                      FractionallySizedBox(
                        widthFactor: 0.9,
                        child: SkeletonBone(height: 11),
                      ),
                      FractionallySizedBox(
                        widthFactor: 0.7,
                        child: SkeletonBone(height: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            gutter,
            22,
            gutter,
            AppLayout.contentBottomPadding,
          ),
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 20,
            children: [
              // The four totals, two to a row on a phone as the block lays
              // them out.
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 14.0;
                  final columns = isPhone ? 2 : 4;

                  final cell =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;

                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: List.generate(
                      4,
                      (_) => SkeletonBone(width: cell, height: 96),
                    ),
                  );
                },
              ),
              const SkeletonRows(rowCount: 5, rowHeight: 64, hasAvatar: false),
            ],
          ),
        ),
      ],
    );
  }
}

/// The person card with its actions decided for this viewer.
class _PersonBlock extends StatelessWidget {
  const _PersonBlock({
    required this.person,
    required this.slug,
    required this.viewerId,
    required this.myBrands,
  });

  final SponsorPerson person;
  final String slug;
  final int? viewerId;
  final List<BrandSummary> myBrands;

  @override
  Widget build(BuildContext context) {
    final actions = sponsorPersonActions(
      person: person,
      slug: slug,
      viewerId: viewerId,
      myBrands: myBrands,
    );

    return BrandPersonBlock(
      person: person,
      message: actions.message,
      canCreateTournament: actions.canCreateTournament,
      onOpenProfile: () => UserProfileRoute(person.nickname).go(context),
      onSignInToMessage: () =>
          SignInRoute(from: SponsorRoute(slug).location).go(context),
      onCreateTournament: () => BrandLaunchRoute(slug).go(context),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/become_sponsor_cta_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_company_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_events_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_hero_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_perk_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_person_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_stats_block.dart';

/// A brand's public page — design variant A, "brand hero".
///
/// Public and unauthenticated on purpose: this is where a tournament header's
/// brand band leads, and it has to render for a signed-out visitor and be
/// crawlable. The authoritative `<head>` is the SSI fragment the backend
/// renders; this is what a browser draws once Flutter boots.
class SponsorPage extends ConsumerWidget {
  const SponsorPage({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.page;
    final page = ref.watch(sponsorPageProvider(slug));

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: page.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 96),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) =>
                  _Message(title: t.notFoundTitle, body: t.notFoundBody),
              data: (data) => _Body(page: data),
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.page});

  final SponsorProfile page;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width > Breakpoints.desktop;
    final gutter = AppLayout.sidePaddingFor(width);
    final perk = page.perk;
    final person = page.person;

    final side = [
      BrandCompanyBlock(company: page.company),
      if (person != null)
        BrandPersonBlock(
          person: person,
          onOpenProfile: () => context.go('/@${person.nickname}'),
        ),
      if (perk != null)
        BrandPerkBlock(perk: perk, accent: page.accent, onCopied: () {}),
      BecomeSponsorCtaBlock(onPressed: () => context.go('/sponsors')),
    ];

    final events = BrandEventsBlock(
      page: page,
      onOpenEvent: (event) => TournamentRoute(event.id).go(context),
    );

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        BrandHeroBlock(
          page: page,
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
              BrandStatsBlock(stats: page.stats),
              const SizedBox(height: 20),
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
            ],
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 96),
      child: Column(
        mainAxisSize: .min,
        children: [
          Text(title, style: AppText.h3, textAlign: .center),
          const SizedBox(height: 8),
          Text(body, style: AppText.caption, textAlign: .center),
        ],
      ),
    );
  }
}

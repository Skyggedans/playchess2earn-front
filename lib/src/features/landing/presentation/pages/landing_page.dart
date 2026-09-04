import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/blocks.dart';

/// The public promo landing (`/welcome`) — the guests' front door. A signed-in
/// visitor never reaches it: the router redirects them to the home lobby.
///
/// Rendered full-bleed (its own [PublicNav], no [MainScaffold] chrome); the hero
/// and the demo stand pull real ongoing games from the public live-games feed.
class LandingPage extends HookWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final howKey = useMemoized(GlobalKey.new);
    final fairKey = useMemoized(GlobalKey.new);
    final faqKey = useMemoized(GlobalKey.new);
    final missionKey = useMemoized(GlobalKey.new);

    void onStart() => const SignUpRoute().go(context);

    void onWatch() => const WatchRoute().go(context);

    void scrollTo(GlobalKey key) {
      final target = key.currentContext;

      if (target == null) return;

      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOut,
      );
    }

    void onSeeFairPlay() => scrollTo(fairKey);

    // The footer's live entries: two routes, and four sections of this page.
    // Everything else in those columns has nowhere to go — see
    // `footerDestinations`.
    void onFollowFooter(String label) {
      switch (label) {
        case 'Tournaments':
          const TournamentsRoute().go(context);
        case 'Watch live':
          onWatch();
        case 'How it works':
          scrollTo(howKey);
        case 'Fair play & anti-cheat':
          scrollTo(fairKey);
        case 'About & mission':
          scrollTo(missionKey);
        case 'FAQ':
          scrollTo(faqKey);
      }
    }

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            const PublicNav(),
            HeroBlock(onStart: onStart, onWatch: onWatch),
            AntiCheatBlock(onSeeFairPlay: onSeeFairPlay),
            HowItWorksBlock(key: howKey),
            const AdvantagesBlock(),
            FairPlayBlock(key: fairKey),
            const ModesBlock(),
            DemosBlock(onOpenWatch: onWatch),
            FaqBlock(key: faqKey),
            MissionBlock(key: missionKey),
            FinalCtaBlock(onStart: onStart, onWatch: onWatch),
            FooterBlock(onFollow: onFollowFooter),
          ],
        ),
      ),
    );
  }
}

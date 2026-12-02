import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// The public promo landing (`/welcome`) — the "about the project" page, open
/// to guests and members alike. The lobby (`/`) is the front door; this is
/// where the menu's About and both footers lead.
///
/// Rendered full-bleed (its own [PublicNav], no [MainScaffold] chrome); the hero
/// and the demo stand pull real ongoing games from the public live-games feed.
class LandingPage extends HookConsumerWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSignedIn = ref.watch(currentUserProvider).value != null;
    final howKey = useMemoized(GlobalKey.new);
    final fairKey = useMemoized(GlobalKey.new);
    final faqKey = useMemoized(GlobalKey.new);
    final missionKey = useMemoized(GlobalKey.new);

    // A member already has the account the sign-up form would make.
    void onStart() => isSignedIn
        ? const HomeRoute().go(context)
        : const SignUpRoute().go(context);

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

    // The footer's live entries: routes, four sections of this page and the
    // support address. Everything else in those columns has nowhere to go —
    // see `FooterDestination`. The pages behind sign-in send a guest there
    // first, through the router's own guard.
    void onFollowFooter(FooterDestination destination) {
      switch (destination) {
        case .lobby || .createGame:
          const HomeRoute().go(context);
        case .tournaments:
          const TournamentsRoute().go(context);
        case .puzzles:
          const PuzzlesRoute().go(context);
        case .variantsGuide:
          const VariantsGuideRoute().go(context);
        case .careers:
          const CareersRoute().go(context);
        case .blog:
          const BlogRoute().go(context);
        case .watchLive:
          onWatch();
        case .howItWorks:
          scrollTo(howKey);
        case .fairPlay:
          scrollTo(fairKey);
        case .aboutAndMission:
          scrollTo(missionKey);
        case .faq:
          scrollTo(faqKey);
        // The page, not the chat: it also carries the address and the brands'
        // door, and it is there when the chat widget is blocked.
        case .contact:
          const ContactRoute().go(context);
        // A section of the settings shell rather than a route of its own, as
        // the lobby's footer has it.
        case .responsiblePlay:
          context.go('/settings/responsible-play');
        case .amlKyc:
          const VerificationRoute().go(context);
        // The lobby's footer reads the same entry as "where we may operate".
        case .licensing:
          const EligibleJurisdictionsRoute().go(context);
        case .termsOfService:
          const TermsRoute().go(context);
        case .privacyPolicy:
          const PrivacyRoute().go(context);
      }
    }

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            PublicNav(onStart: onStart, onWatch: onWatch),
            HeroBlock(onStart: onStart, onWatch: onWatch),
            AntiCheatBlock(onSeeFairPlay: onSeeFairPlay),
            HowItWorksBlock(key: howKey),
            const AdvantagesBlock(),
            AiCoachBlock(onStart: onStart),
            FairPlayBlock(
              key: fairKey,
              onReadPolicy: () => const FairPlayRoute().go(context),
            ),
            const ModesBlock(),
            DemosBlock(onOpenWatch: onWatch),
            CreatorsBlock(
              onOpenSponsors: () => const SponsorsRoute().go(context),
              onOpenTournaments: () => const TournamentsRoute().go(context),
            ),
            FaqBlock(key: faqKey),
            const BuildingBlock(),
            MissionBlock(key: missionKey),
            FinalCtaBlock(onStart: onStart, onWatch: onWatch),
            FooterBlock(onFollow: onFollowFooter),
          ],
        ),
      ),
    );
  }
}

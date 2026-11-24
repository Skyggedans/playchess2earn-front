import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/footer_block.dart';

/// Takes [destination] to its own route.
///
/// The home page answers two of these with anchors into itself (the lobby and
/// the create-game rail) and hands the rest here; anywhere else those two are
/// the home page, where both of them live.
void goToFooterDestination(
  BuildContext context,
  HomeFooterDestination destination,
) {
  switch (destination) {
    case .lobby || .createGame:
      const HomeRoute().go(context);
    case .fairPlay:
      // The explainer, not the player's own stats, which say nothing about
      // fair play (EG-772).
      const FairPlayRoute().go(context);
    case .aboutMission:
      // The landing is the "about the project" page, and tells the story the
      // mission band only opens.
      const WelcomeRoute().go(context);
    case .tournaments:
      const TournamentsRoute().go(context);
    case .watchLive:
      const WatchRoute().go(context);
    case .puzzles:
      const PuzzlesRoute().go(context);
    case .variantsGuide:
      const VariantsGuideRoute().go(context);
    case .careers:
      const CareersRoute().go(context);
    case .blog:
      const BlogRoute().go(context);
    case .responsiblePlay:
      // A section of the settings shell rather than a route of its own — the
      // same path create_game and the deposit step already use.
      context.go('/settings/responsible-play');
    case .amlKyc:
      const VerificationRoute().go(context);
    case .jurisdictions:
      const EligibleJurisdictionsRoute().go(context);
    case .terms:
      const TermsRoute().go(context);
    case .privacy:
      const PrivacyRoute().go(context);
    // The page, not the chat — as the landing's footer has it.
    case .contact:
      const ContactRoute().go(context);
  }
}

/// The home footer as the rest of the site carries it: the same columns, every
/// live entry going to its route (EG-839).
///
/// Full-bleed, so a page puts it below its reading column, not inside it.
class SiteFooter extends StatelessWidget {
  const SiteFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return FooterBlock(
      onFollow: (destination) => goToFooterDestination(context, destination),
    );
  }
}

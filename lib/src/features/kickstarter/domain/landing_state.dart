import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';

/// The status plate on the landing's hero (EG-876).
enum LandingBadge { comingSoon, live, funded, ended }

/// What the hero's main button does.
enum LandingAction { notifyMe, backOnKickstarter, viewCampaign }

typedef LandingState = ({
  LandingBadge badge,
  LandingAction action,
  bool showsProgress,
});

/// The landing follows the campaign's status as the admin set it: before
/// launch it collects launch alerts, while live it sends people to back the
/// campaign and shows its progress, and afterwards it points at the campaign.
/// A status this build does not know reads as before launch, so a new server
/// word never sends anybody to a page that may not be live.
LandingState landingStateFor(KickstarterCampaign campaign) =>
    switch (campaign.status) {
      .live => (
        badge: LandingBadge.live,
        action: LandingAction.backOnKickstarter,
        showsProgress: true,
      ),
      .funded => (
        badge: LandingBadge.funded,
        action: LandingAction.viewCampaign,
        showsProgress: true,
      ),
      .ended => (
        badge: LandingBadge.ended,
        action: LandingAction.viewCampaign,
        showsProgress: false,
      ),
      .prelaunch || .unknown => (
        badge: LandingBadge.comingSoon,
        action: LandingAction.notifyMe,
        showsProgress: false,
      ),
    };

/// Pledged over goal for the progress bar, at most 1; null without a goal.
double? progressOf(KickstarterCampaign campaign) {
  final goal = campaign.goalCents;

  if (goal == null || goal <= 0) return null;

  final pledged = campaign.pledgedCents ?? 0;

  return (pledged / goal).clamp(0, 1).toDouble();
}

/// Every link to Kickstarter goes through `/r/{tag}`, so the click is counted
/// and the redirect follows the campaign's status: the visitor's own first
/// tag when they arrived through a creator, otherwise the site's.
String kickstarterOutLink(String origin, String? tag) =>
    '$origin/r/${tag ?? 'site'}';

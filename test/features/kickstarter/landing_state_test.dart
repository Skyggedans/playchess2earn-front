import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/landing_state.dart';

KickstarterCampaign _campaign(
  KickstarterCampaignStatus status, {
  int? goal,
  int? pledged,
}) =>
    KickstarterCampaign(status: status, goalCents: goal, pledgedCents: pledged);

/// What the landing shows for each campaign status (EG-876).
void main() {
  test(
    'before launch the page asks to be told at launch, with no progress',
    () {
      final state = landingStateFor(
        _campaign(.prelaunch, goal: 100, pledged: 0),
      );

      expect(state.badge, LandingBadge.comingSoon);
      expect(state.action, LandingAction.notifyMe);
      expect(state.showsProgress, isFalse);
    },
  );

  test('a live campaign sends people to back it and shows its progress', () {
    final state = landingStateFor(_campaign(.live, goal: 100, pledged: 40));

    expect(state.badge, LandingBadge.live);
    expect(state.action, LandingAction.backOnKickstarter);
    expect(state.showsProgress, isTrue);
  });

  test('a funded or ended campaign points at the campaign page', () {
    expect(landingStateFor(_campaign(.funded)).badge, LandingBadge.funded);
    expect(
      landingStateFor(_campaign(.funded)).action,
      LandingAction.viewCampaign,
    );
    expect(landingStateFor(_campaign(.ended)).badge, LandingBadge.ended);
    expect(
      landingStateFor(_campaign(.ended)).action,
      LandingAction.viewCampaign,
    );
  });

  test('an unknown status reads as before launch, never as live', () {
    expect(landingStateFor(_campaign(.unknown)).action, LandingAction.notifyMe);
  });

  test('progress is pledged over goal, capped for the bar, absent without a '
      'goal', () {
    expect(progressOf(_campaign(.live, goal: 200, pledged: 50)), 0.25);
    expect(progressOf(_campaign(.live, goal: 100, pledged: 250)), 1);
    expect(progressOf(_campaign(.live, pledged: 250)), isNull);
    expect(progressOf(_campaign(.live, goal: 0, pledged: 1)), isNull);
  });

  test('every link to Kickstarter goes through /r/ with the visitor\'s '
      'tag, or the site\'s own', () {
    expect(
      kickstarterOutLink('https://playinchess.com', 'chessqueen-yt'),
      'https://playinchess.com/r/chessqueen-yt',
    );
    expect(
      kickstarterOutLink('https://playinchess.com', null),
      'https://playinchess.com/r/site',
    );
  });
}

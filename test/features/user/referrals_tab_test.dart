import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/application/referral_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/referrals_tab.dart';

import 'referral_fixtures.dart';

/// Every read is stubbed: the tab has no fixture branch left, so a test that
/// does not override its providers is a test against the network.
///
/// Width 420 forces the stacked layout, which keeps the rail inside the 800px
/// test viewport instead of overflowing it horizontally.
Future<void> _pump(WidgetTester tester) =>
    _pumpWithSummary(tester, referralSummaryFixture);
Future<void> _pumpWithSummary(
  WidgetTester tester,
  ReferralSummary summary, {
  List<ReferralInvite>? invites,
  List<ReferralHistoryEntry>? history,
  ReferralLeaderboard? leaderboard,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        referralSummaryProvider.overrideWith((ref) async => summary),
        referralInvitesProvider.overrideWith(
          (ref) async => invites ?? referralInvitesFixture,
        ),
        referralHistoryProvider.overrideWith(
          (ref) async => history ?? referralHistoryFixture,
        ),
        referralLeaderboardProvider.overrideWith(
          (ref) async => leaderboard ?? referralLeaderboardFixture,
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: 420, child: ReferralsTab(userId: 1)),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the invite hero with the code and link', (tester) async {
    await _pump(tester);

    expect(find.text('WINGED004'), findsOneWidget);
    expect(find.text('Bring people you enjoy playing with.'), findsOneWidget);
    // The link is split into a dimmed scheme + the rest, so match the row.
    expect(find.textContaining('playinchess.com/join/WINGED004'), findsWidgets);
  });

  testWidgets('renders the three how-it-works steps', (tester) async {
    await _pump(tester);

    expect(find.text('Share your link'), findsOneWidget);
    expect(find.text('They play their first paid game'), findsOneWidget);
    expect(find.text('You both get a reward'), findsOneWidget);
  });

  testWidgets('renders the funnel with all three stages and counts', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Invited'), findsOneWidget);
    // "Joined" and "Active" are also the invite-list status pills.
    expect(find.text('Joined'), findsWidgets);
    expect(find.text('Active'), findsWidgets);

    expect(find.text('24'), findsOneWidget);
    expect(find.text('11'), findsOneWidget);
    // 7 active — also the demo user's leaderboard count, hence findsWidgets.
    expect(find.text('7'), findsWidgets);
  });

  testWidgets('funnel shows the conversion to paid play', (tester) async {
    await _pump(tester);

    // 7 of 24 invited reach paid play.
    expect(find.text('29% reach paid play'), findsOneWidget);
  });

  testWidgets('renders the invites list with statuses', (tester) async {
    await _pump(tester);

    expect(find.text('pawn_stars99'), findsWidgets);
    expect(find.text('deepfork'), findsOneWidget);
    expect(find.text("Hasn't staked a game yet"), findsWidgets);
    expect(find.text('Played their first paid game'), findsWidgets);
  });

  testWidgets('invites card is marked private', (tester) async {
    await _pump(tester);

    expect(find.text('Private · only you see this'), findsOneWidget);
  });

  testWidgets('renders the reward split', (tester) async {
    await _pump(tester);

    expect(find.text('25.00'), findsOneWidget);
    expect(find.text('10.00'), findsOneWidget);
    expect(find.text('35.00'), findsOneWidget);
  });

  // `available` is what ReferralPayoutService has ALREADY credited into the
  // wallet, so there is nothing to withdraw FROM here — the CTA points at where
  // the money already is. (It was permanently disabled while MoneyService was
  // still a stub; it no longer is.)
  testWidgets('rewards that have landed point at the balance', (tester) async {
    await _pump(tester);

    final button = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Open your balance'),
        matching: find.byType(FilledButton),
      ),
    );

    expect(button.enabled, isTrue);
    expect(find.text('Paid into your balance'.toUpperCase()), findsOneWidget);
  });

  testWidgets('an account with nothing credited says so, and stays inert', (
    tester,
  ) async {
    await _pumpWithSummary(
      tester,
      referralSummaryFixture.copyWith(
        available: 0,
        clearing: 0,
        earnedTotal: 0,
      ),
    );

    final button = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('No rewards yet'),
        matching: find.byType(FilledButton),
      ),
    );

    expect(button.onPressed, isNull);
    expect(button.enabled, isFalse);
  });

  testWidgets('renders the reward history with a clearing row', (tester) async {
    await _pump(tester);

    expect(find.text('Reward history'), findsOneWidget);
    expect(find.text(r'+$5.00'), findsWidgets);
    // Twice: the rewards-card split label, and the held row's own marker.
    expect(find.text('CLEARING'), findsNWidgets(2));
  });

  testWidgets('renders the leaderboard with the own row badged', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Referrer leaderboard'), findsOneWidget);
    expect(find.text('opening_theory'), findsOneWidget);
    expect(find.text('winged004'), findsOneWidget);
    expect(find.text('YOU'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
  });

  testWidgets('opted-in leaderboard offers going anonymous', (tester) async {
    await _pump(tester);

    expect(find.text('Your name is visible to others.'), findsOneWidget);
    expect(find.text('Go anonymous'), findsOneWidget);
  });

  testWidgets('renders the trust note', (tester) async {
    await _pump(tester);

    expect(
      find.textContaining('Games are decided over the board.'),
      findsOneWidget,
    );
  });

  group('empty state', () {
    testWidgets('replaces the funnel and invites when nobody has joined', (
      tester,
    ) async {
      await _pumpWithSummary(
        tester,
        const ReferralSummary(
          code: 'WINGED004',
          link: 'https://playinchess.com/join/WINGED004',
          referrerReward: 5,
          friendBonus: 3,
          invitedCount: 0,
          joinedCount: 0,
          activeCount: 0,
          available: 0,
          clearing: 0,
          earnedTotal: 0,
          leaderboardPrivacy: .opted,
        ),
      );

      expect(find.text("You haven't invited anyone yet"), findsOneWidget);
      expect(find.text('STEP 1 OF 3 · SHARE YOUR LINK'), findsOneWidget);
      // The funnel and invites list give way to the empty state.
      expect(find.text('Your funnel'), findsNothing);
      expect(find.text('Your invites'), findsNothing);
      // With nothing accrued there is no history to show either.
      expect(find.text('Reward history'), findsNothing);
    });
  });

  group('leaderboard privacy', () {
    testWidgets('hidden shows the opt-in prompt instead of a ranking', (
      tester,
    ) async {
      await _pumpWithSummary(
        tester,
        referralSummaryFixture.copyWith(leaderboardPrivacy: .hidden),
      );

      expect(find.text('Join the leaderboard'), findsOneWidget);
      expect(find.text('opening_theory'), findsNothing);
    });

    testWidgets('anonymous offers showing the name', (tester) async {
      await _pumpWithSummary(
        tester,
        referralSummaryFixture.copyWith(leaderboardPrivacy: .anon),
        leaderboard: const ReferralLeaderboard(
          privacy: .anon,
          entries: [
            ReferralLeaderboardEntry(
              rank: 1,
              region: 'PH',
              activeCount: 29,
              earned: 145,
              isMe: false,
            ),
          ],
        ),
      );

      expect(find.text('You appear anonymously.'), findsOneWidget);
      expect(find.text('Show my name'), findsOneWidget);
      // An anonymised row is nameless and wears the placeholder avatar.
      expect(find.text('Anonymous player'), findsOneWidget);
      expect(find.text('?'), findsOneWidget);
    });
  });

  testWidgets('the tab must open on its page heading and what it is for', (
    tester,
  ) async {
    await _pump(tester);

    final heading = find.text('Referrals');
    final blurb = find.text(
      'Invite players you’d enjoy a game with. See who joins, the rewards '
      'you’ve received and where you stand among other inviters.',
    );

    expect(heading, findsOneWidget);
    expect(blurb, findsOneWidget);
    // Above the invite hero, not somewhere down the column.
    expect(
      tester.getRect(heading).bottom,
      lessThan(
        tester.getRect(find.text('Bring people you enjoy playing with.')).top,
      ),
    );
    expect(tester.getSize(heading).height, greaterThan(0));
  });
}

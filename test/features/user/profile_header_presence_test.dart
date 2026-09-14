import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_create_dialog.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_header.dart';

import 'profile_fixtures.dart';

/// The header's two figures that used to be answered by the client itself,
/// and the one action only the owner gets.
///
/// `active` was hardcoded to an empty string for every profile but your own, so
/// a profile never said whether the person was there — while the leaderboard
/// and the friends list had been answering it, under the same privacy setting,
/// the whole time. And the reputation chip derived its band from the score with
/// the client's own copy of the ladder, while the Reputation tab on the same
/// page read the server's.
Future<void> _pump(
  WidgetTester tester, {
  String active = '',
  bool isOnline = false,
  bool isOwn = false,
  int? reputation = 80,
  ReputationBand? band = ReputationBand.good,
}) async {
  await tester.binding.setSurfaceSize(const Size(1400, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProfileHeader(
                user: profileUserFixture(
                  name: 'susanin',
                  active: active,
                  isOnline: isOnline,
                  reputation: reputation,
                  reputationBand: band,
                ),
                userId: 7,
                isOwn: isOwn,
                onReputationTap: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  testWidgets('a stranger who is there says so on their own line', (
    tester,
  ) async {
    await _pump(tester, active: 'Online now', isOnline: true);

    expect(find.text('Online now'), findsOneWidget);
  });

  testWidgets('a stranger who is not says when they were', (tester) async {
    await _pump(tester, active: 'Last seen 3 h ago');

    expect(find.text('Last seen 3 h ago'), findsOneWidget);
  });

  testWidgets('a profile that will not say draws no presence segment', (
    tester,
  ) async {
    // An empty string, which is what `presenceLabel` returns for a null
    // presence — the account's privacy setting does not admit this viewer.
    await _pump(tester);

    expect(find.textContaining('Online'), findsNothing);
    expect(find.textContaining('Last seen'), findsNothing);
  });

  testWidgets('the chip is coloured by the band the server sent', (
    tester,
  ) async {
    // 80 is GOOD by the ladder both sides share. The point of the test is that
    // the widget is told, not that it agrees with a local computation.
    await _pump(tester, reputation: 80, band: ReputationBand.good);

    final chip = tester.widget<ReputationChip>(find.byType(ReputationChip));

    expect(chip.band, ReputationBand.good);
  });

  testWidgets('the server is believed even when it disagrees with the ladder', (
    tester,
  ) async {
    // The whole reason to send it: the day a threshold moves, the header must
    // follow the server rather than its own copy of the numbers.
    await _pump(tester, reputation: 80, band: ReputationBand.warning);

    final chip = tester.widget<ReputationChip>(find.byType(ReputationChip));

    expect(chip.band, ReputationBand.warning);
    expect(find.textContaining('Warning'), findsOneWidget);
  });

  testWidgets('no band means no chip, rather than a guessed colour', (
    tester,
  ) async {
    await _pump(tester, reputation: 80, band: null);

    expect(find.byType(ReputationChip), findsNothing);
  });

  testWidgets('no score means no chip either', (tester) async {
    await _pump(tester, reputation: null);

    expect(find.byType(ReputationChip), findsNothing);
  });

  testWidgets('the owner can create a tournament from their own header', (
    tester,
  ) async {
    await _pump(tester, isOwn: true);

    expect(find.text('Create tournament'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('the owner\'s Create tournament opens the same wizard', (
    tester,
  ) async {
    await _pump(tester, isOwn: true);

    await tester.tap(find.text('Create tournament'));
    await tester.pumpAndSettle();

    expect(find.byType(TournamentCreateDialog), findsOneWidget);
  });

  testWidgets('a visitor is not offered to create a tournament', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Create tournament'), findsNothing);
  });
}

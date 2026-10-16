import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/campaign_edit_dialog.dart';

import 'sponsor_fakes.dart';

/// Opens the dialog behind a button, over a repository that knows the tiers.
///
/// Returns the repository so a test can read what was written to it.
Future<FakeSponsorRepository> _open(
  WidgetTester tester, {
  String? package,
  SponsorCampaign? campaign,
}) async {
  final repository = FakeSponsorRepository()
    ..nextPackages = sponsorPackagesFixture();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showCampaignEditDialog(
                  context,
                  slug: 'nordwing',
                  campaign: campaign,
                  package: package,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();

  return repository;
}

Finder get _money => find.byType(TextFormField);

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(field, text);
  await tester.pump();
}

void main() {
  testWidgets(
    'an edited campaign\'s budgets arrive as digits the field parses',
    (tester) async {
      // The page groups money as `20,000`; a field holding that would read back
      // as nothing, and saving would zero the budget.
      const campaign = SponsorCampaign(
        id: 7,
        name: 'Spring arenas',
        status: .draft,
        prizeBoostBudget: 20000,
        missionBudget: 1500,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sponsorRepositoryProvider.overrideWith(
              (ref) => FakeSponsorRepository(),
            ),
          ],
          child: TranslationProvider(
            child: MaterialApp(
              theme: darkTheme,
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showCampaignEditDialog(
                      context,
                      slug: 'nordwing',
                      campaign: campaign,
                    ),
                    child: const Text('edit'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('edit'));
      await tester.pumpAndSettle();

      final fields = tester
          .widgetList<EditableText>(find.byType(EditableText))
          .map((field) => field.controller.text);

      expect(fields, containsAll(['20000', '1500']));
      expect(fields, isNot(contains('20,000')));
    },
  );

  group('the package chip', () {
    testWidgets('Series says its floor and its term', (tester) async {
      await _open(tester, package: 'series');

      expect(find.byKey(E2eKeys.campaignPackageChip), findsOneWidget);
      expect(
        find.text('Series Partner · from ◎2,500 · 30 days'),
        findsOneWidget,
      );
    });

    testWidgets('Event says its floor and no term', (tester) async {
      await _open(tester, package: 'event');

      expect(find.text('Event Sponsor · from ◎500'), findsOneWidget);
    });

    testWidgets('a campaign opened without a package has no chip', (
      tester,
    ) async {
      await _open(tester);

      expect(find.byKey(E2eKeys.campaignPackageChip), findsNothing);
      expect(find.textContaining('starts at'), findsNothing);
    });
  });

  group('the package minimum, as the user types', () {
    testWidgets('prize boosts plus missions under the floor say so', (
      tester,
    ) async {
      await _open(tester, package: 'series');

      await _type(tester, _money.at(0), '1000');
      await _type(tester, _money.at(1), '500');

      expect(
        find.text(
          'Series Partner starts at ◎2,500: prize boosts plus missions.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the message goes once the two reach the floor together', (
      tester,
    ) async {
      await _open(tester, package: 'series');

      await _type(tester, _money.at(0), '1000');
      await _type(tester, _money.at(1), '500');
      await _type(tester, _money.at(0), '2000');

      expect(find.textContaining('starts at'), findsNothing);
    });

    testWidgets('a campaign without a package is never held to a floor', (
      tester,
    ) async {
      await _open(tester);
      await _type(tester, _money.at(0), '10');

      expect(find.textContaining('starts at'), findsNothing);
    });
  });

  group('the package on the wire', () {
    testWidgets('a new campaign is created under the chosen package', (
      tester,
    ) async {
      final repository = await _open(tester, package: 'series');

      await tester.enterText(find.byType(TextField).first, 'Autumn series');
      await _type(tester, _money.at(0), '2000');
      await _type(tester, _money.at(1), '600');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final write = repository.lastCampaignWrite!;

      expect(write.packageId, 'series');
      expect(write.prizeBoostBudget, 2000);
      expect(write.missionBudget, 600);
      expect(repository.nextCampaigns.single.packageId, 'series');
    });

    testWidgets('an edit never hands a package over, even for a package one', (
      tester,
    ) async {
      final repository = await _open(
        tester,
        campaign: const SponsorCampaign(
          id: 7,
          name: 'Autumn series',
          status: .draft,
          prizeBoostBudget: 2000,
          missionBudget: 600,
          packageId: 'series',
        ),
      );

      // The package is still on screen: it is part of what the campaign is.
      expect(find.byKey(E2eKeys.campaignPackageChip), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repository.lastCampaignWrite, isNotNull);
      expect(repository.lastCampaignWrite!.packageId, isNull);
    });
  });
}

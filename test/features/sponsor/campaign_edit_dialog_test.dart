import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/campaign_edit_dialog.dart';

import 'sponsor_fakes.dart';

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
}

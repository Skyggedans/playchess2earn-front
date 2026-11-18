import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/reputation_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/reputation_tab.dart';

const _userId = 7;

Future<void> _pump(
  WidgetTester tester, {
  required bool isOwn,
  ValueChanged<String>? onSelectTab,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reputationProvider(_userId).overrideWith(
          (ref) async =>
              const Reputation(score: 92, band: .excellent, trend: []),
        ),
        reputationEventsProvider(_userId).overrideWith((ref) async => const []),
        currentUserProvider.overrideWith((ref) async => null),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                // Narrow -> single-column layout so the rail stacks below the
                // main content and scrolls into view (no horizontal overflow
                // past the 800px test viewport).
                width: 420,
                child: ReputationTab(
                  userId: _userId,
                  isOwn: isOwn,
                  nickname: 'vasilisa_andrevna',
                  onSelectTab: onSelectTab ?? (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the demo score, cards and a rule row', (tester) async {
    await _pump(tester, isOwn: true);

    // Ring dial label (own demo score).
    expect(find.text('92'), findsOneWidget);
    expect(find.text('What moves the score'), findsOneWidget);
    expect(find.text('Bands & consequences'), findsOneWidget);
    expect(find.text('Your reputation history'), findsOneWidget);
    expect(find.text('Engine assistance'), findsOneWidget);
  });

  /// The mockup's Reputation card carries "Report player" on somebody else's
  /// profile (EG-774). It files the same game report the header's ⋯ menu
  /// does — there is no second, unsendable report behind it.
  testWidgets('a visitor can report the player from the Reputation card, '
      'through the same dialog as the header menu', (tester) async {
    await _pump(tester, isOwn: false);

    expect(find.text('Public reputation record'), findsOneWidget);
    expect(find.text('Report player'), findsOneWidget);

    await tester.tap(find.text('Report player'));
    await tester.pumpAndSettle();

    expect(find.text('Report vasilisa_andrevna'), findsOneWidget);
    expect(
      find.textContaining('You have not played vasilisa_andrevna'),
      findsOneWidget,
    );
  });

  testWidgets('one\'s own Reputation card offers no report', (tester) async {
    await _pump(tester, isOwn: true);

    expect(find.text('Report player'), findsNothing);
  });

  testWidgets('Open the Tribunal switches to the tribunal tab', (tester) async {
    String? selected;

    await _pump(tester, isOwn: true, onSelectTab: (key) => selected = key);

    await tester.ensureVisible(find.text('Open the Tribunal →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open the Tribunal →'));
    await tester.pumpAndSettle();

    expect(selected, 'tribunal');
  });
}

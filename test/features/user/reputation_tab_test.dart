import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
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

  /// There is no endpoint to report a player to. The button used to say
  /// "Report submitted — our team will review it." having sent nothing at all,
  /// which is worse than no button: the reader believes it is handled.
  testWidgets('offers no report it cannot send, to anyone', (tester) async {
    await _pump(tester, isOwn: true);

    expect(find.text('Report player'), findsNothing);
    expect(find.text('Public reputation record'), findsNothing);

    await _pump(tester, isOwn: false);

    expect(find.text('Public reputation record'), findsOneWidget);
    expect(find.text('Report player'), findsNothing);
    expect(find.textContaining('Report submitted'), findsNothing);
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

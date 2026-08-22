import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/application/reputation_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/reputation_tab.dart';

const _userId = 7;

Future<void> _pump(
  WidgetTester tester, {
  required int score,
  required ReputationBand band,
  bool isOwn = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reputationProvider(_userId).overrideWith(
          (ref) => Future.value(
            Reputation(score: score, band: band, trend: const []),
          ),
        ),
        reputationEventsProvider(
          _userId,
        ).overrideWith((ref) => Future.value(const <ReputationEvent>[])),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: 420,
                child: ReputationTab(
                  user: profileMe,
                  userId: _userId,
                  isOwn: isOwn,
                  onSelectTab: (_) {},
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
  testWidgets('a warned account is told what it is limited to', (tester) async {
    await _pump(tester, score: 58, band: ReputationBand.warning);

    expect(find.text('Your account is limited'), findsOneWidget);
    // The perks line, and it names only what is actually enforced. `findsWidgets`
    // because the band ladder in the rail lists every tier's perks as a
    // reference table — the banner is the copy of it that is about the reader.
    expect(find.textContaining('Stake capped at \$10'), findsWidgets);
    expect(find.textContaining('payouts held 48 hours'), findsWidgets);
  });

  /// A restriction with no way out reads as a punishment. This one lifts itself.
  testWidgets('the banner says how the restriction ends', (tester) async {
    await _pump(tester, score: 41, band: ReputationBand.restricted);

    expect(find.text('Your account is restricted'), findsOneWidget);
    expect(find.textContaining('recovers on its own'), findsOneWidget);
  });

  testWidgets('a healthy account is shown no banner', (tester) async {
    await _pump(tester, score: 92, band: ReputationBand.excellent);

    expect(find.text('Your account is limited'), findsNothing);
    expect(find.text('Your account is restricted'), findsNothing);
  });

  /// A visitor is not the person under the restriction, and telling them about
  /// it would be gossip.
  testWidgets('a visitor is not told about somebody else s limits', (
    tester,
  ) async {
    await _pump(
      tester,
      score: 41,
      band: ReputationBand.restricted,
      isOwn: false,
    );

    expect(find.text('Your account is restricted'), findsNothing);
  });

  /// The copy used to promise "escrow-only payouts", which describes nothing
  /// that exists, and "re-verification required", which nothing in this product
  /// can perform. Pinned so neither comes back.
  testWidgets('the perks claim nothing the platform cannot do', (tester) async {
    await _pump(tester, score: 41, band: ReputationBand.restricted);

    expect(find.textContaining('escrow-only'), findsNothing);
    expect(find.textContaining('re-verification'), findsNothing);
    expect(
      find.textContaining('payouts reviewed before release'),
      findsWidgets,
    );
    expect(find.textContaining('e-mail re-confirmation'), findsWidgets);
  });
}

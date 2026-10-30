import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/application/reputation_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/reputation_tab.dart';

/// The case tag in the reputation history, as a link (EG-673).
///
/// The router has parsed ?case= and the archive has expanded that verdict
/// since the archive shipped; nothing in the app ever built such an address.
/// The mockup marks this very tag as clickable (design/profile.css:218-219),
/// and it was a static yellow label.
const _userId = 7;

ReputationEvent _event({int? caseId}) => ReputationEvent(
  id: 1,
  createdAt: DateTime(2026, 6, 16),
  delta: -40,
  reason: 'Tribunal verdict: engine assistance',
  source: .tribunal,
  caseId: caseId,
);

Future<void> _pump(WidgetTester tester, List<ReputationEvent> events) async {
  final router = GoRouter(
    initialLocation: '/@me/reputation',
    routes: [
      GoRoute(
        path: '/@me/:tab',
        builder: (_, state) => Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                Text(
                  '${state.pathParameters['tab']}'
                  '?case=${state.uri.queryParameters['case'] ?? '-'}',
                ),
                SizedBox(
                  width: 560,
                  child: ReputationTab(
                    userId: _userId,
                    isOwn: true,
                    onSelectTab: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reputationProvider(_userId).overrideWith(
          (ref) async => const Reputation(score: 52, band: .warning, trend: []),
        ),
        reputationEventsProvider(_userId).overrideWith((ref) async => events),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the case a reputation event names opens that verdict', (
    tester,
  ) async {
    await _pump(tester, [_event(caseId: 1531)]);

    final tag = find.text('case #1531');

    expect(tag, findsOneWidget);

    await tester.ensureVisible(tag);
    await tester.tap(tag);
    await tester.pumpAndSettle();

    expect(find.text('tribunal?case=1531'), findsOneWidget);
  });

  testWidgets('an event that names no case stays a label, not a dead link', (
    tester,
  ) async {
    // Most reputation events have no case at all — a fair-play adjustment, a
    // decay. A tappable tag that goes to the tab with nothing selected would
    // be worse than the label it replaced.
    await _pump(tester, [_event()]);

    expect(find.textContaining('case #'), findsNothing);
    expect(find.text('reputation?case=-'), findsOneWidget);
  });
}

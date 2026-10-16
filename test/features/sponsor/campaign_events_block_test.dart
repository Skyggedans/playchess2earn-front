import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/brand_campaign_page.dart';

import 'sponsor_fakes.dart';

/// The events block of the campaign page: which controls it offers when, and
/// that what the server answers to an attach or a detach becomes the page.
void main() {
  group('which controls show', () {
    testWidgets('a draft offers Add events and Remove, not + New event', (
      tester,
    ) async {
      await _pump(tester, _repository(status: .draft));

      expect(find.byKey(E2eKeys.campaignAddEvents), findsOneWidget);
      expect(find.byKey(E2eKeys.campaignNewEvent), findsNothing);
      expect(find.byKey(E2eKeys.campaignEventRemove('held01')), findsOneWidget);
    });

    testWidgets('a live campaign taking events offers both, but no Remove', (
      tester,
    ) async {
      await _pump(tester, _repository(status: .live, takesEvents: true));

      expect(find.byKey(E2eKeys.campaignAddEvents), findsOneWidget);
      expect(find.byKey(E2eKeys.campaignNewEvent), findsOneWidget);
      expect(find.byKey(E2eKeys.campaignEventRemove('held01')), findsNothing);
    });

    testWidgets('a live campaign past its term offers neither', (tester) async {
      await _pump(tester, _repository(status: .live));

      expect(find.byKey(E2eKeys.campaignAddEvents), findsNothing);
      expect(find.byKey(E2eKeys.campaignNewEvent), findsNothing);
    });

    testWidgets('a closed campaign offers nothing', (tester) async {
      await _pump(tester, _repository(status: .cancelled));

      expect(find.byKey(E2eKeys.campaignAddEvents), findsNothing);
      expect(find.byKey(E2eKeys.campaignEventRemove('held01')), findsNothing);
    });
  });

  testWidgets('+ New event carries the campaign to the launch flow', (
    tester,
  ) async {
    final router = await _pump(
      tester,
      _repository(status: .live, takesEvents: true),
    );

    await tester.tap(find.byKey(E2eKeys.campaignNewEvent));
    await tester.pumpAndSettle();

    final uri = router.routerDelegate.currentConfiguration.uri;

    expect(uri.path, '/brand/nordwing/launch');
    expect(uri.queryParameters['campaign'], '7');
  });

  testWidgets('adding events shows the answer without reading the campaign', (
    tester,
  ) async {
    final repository = _repository(status: .draft)
      ..nextAvailable = [availableEventFixture('new001', name: 'Friday Blitz')];

    await _pump(tester, repository);

    final readsBefore = repository.campaignCalls;

    await tester.tap(find.byKey(E2eKeys.campaignAddEvents));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(E2eKeys.availableEventRow('new001')));
    await tester.pump();
    await tester.tap(find.byKey(E2eKeys.availableEventsSubmit));
    await tester.pumpAndSettle();

    expect(repository.attached, [
      ['new001'],
    ]);
    expect(find.text('Friday Blitz'), findsOneWidget);
    expect(repository.campaignCalls, readsBefore);
  });

  testWidgets('removing an event drops it from the page', (tester) async {
    final repository = _repository(status: .draft);

    await _pump(tester, repository);

    expect(find.text('Held Cup'), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.campaignEventRemove('held01')));
    await tester.pumpAndSettle();

    expect(repository.detached, ['held01']);
    expect(find.text('Held Cup'), findsNothing);
  });

  testWidgets('an event that has missions says to remove them first', (
    tester,
  ) async {
    final repository = _repository(status: .draft);

    await _pump(tester, repository);

    repository.failWith = DioException(
      requestOptions: RequestOptions(path: '/events'),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: '/events'),
        statusCode: 409,
        data: {'error': 'SPONSOR_EVENT_HAS_MISSIONS', 'message': 'nope'},
      ),
    );

    await tester.tap(find.byKey(E2eKeys.campaignEventRemove('held01')));
    await tester.pumpAndSettle();

    expect(find.text("Remove this event's missions first."), findsOneWidget);
    expect(find.text('Held Cup'), findsOneWidget);
  });
}

FakeSponsorRepository _repository({
  required SponsorCampaignStatus status,
  bool takesEvents = false,
}) => FakeSponsorRepository()
  ..nextCampaigns = [
    SponsorCampaign(
      id: 7,
      name: 'Spring arenas',
      status: status,
      takesEvents: takesEvents,
      events: [
        SponsorCampaignEvent(
          tournamentId: 'held01',
          tournament: availableEventFixture(
            'held01',
            name: 'Held Cup',
          ).tournament,
        ),
      ],
    ),
  ];

Future<GoRouter> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/brand/nordwing/campaigns/7',
    routes: [
      GoRoute(
        path: '/brand/nordwing/campaigns/7',
        builder: (_, _) => const Scaffold(
          body: BrandCampaignPage(slug: 'nordwing', campaignId: 7),
        ),
      ),
      GoRoute(
        path: '/brand/:slug/launch',
        builder: (_, _) => const Scaffold(body: Text('the launch flow')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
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

  return router;
}

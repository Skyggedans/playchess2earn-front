import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/available_events_dialog.dart';

import 'sponsor_fakes.dart';

/// Putting the brand's own upcoming events into a campaign.
///
/// The list is the server's word: a row it blocked is shown with the reason and
/// cannot be picked, so nobody fills a selection in and learns at the end.
void main() {
  testWidgets('a row shows the event and picking two counts them', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextAvailable = [
        availableEventFixture('aaa111', name: 'Friday Blitz', players: 12),
        availableEventFixture('bbb222', name: 'Saturday Rapid', players: 1),
      ];

    await _pump(tester, repository);

    expect(find.text('Add your events'), findsOneWidget);
    expect(find.text('Friday Blitz'), findsOneWidget);
    expect(find.textContaining('12 players'), findsOneWidget);
    expect(find.text('Rated'), findsNWidgets(2));

    await tester.tap(find.byKey(E2eKeys.availableEventRow('aaa111')));
    await tester.pump();
    await tester.tap(find.byKey(E2eKeys.availableEventRow('bbb222')));
    await tester.pump();

    expect(find.text('Add 2 events'), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.availableEventRow('bbb222')));
    await tester.pump();

    expect(find.text('Add 1 event'), findsOneWidget);
  });

  testWidgets(
    'every row says, to a screen reader, what it is and where it stands',
    (tester) async {
      // A bare Checkbox and a column of Texts: a screen reader read the name and
      // the chip and said nothing about whether the box was ticked, which is the
      // one thing this dialog is for.
      final handle = tester.ensureSemantics();

      final repository = FakeSponsorRepository()
        ..nextAvailable = [
          availableEventFixture('aaa111', name: 'Friday Blitz'),
          availableEventFixture(
            'bbb222',
            name: 'Kids Cup',
            eventClass: .youth,
          ).copyWith(blockedReason: .youthMoneyMission),
        ];

      await _pump(tester, repository);

      final labels = t.sponsor.brand.campaigns.detail.available;

      String labelOf(String id) =>
          tester.getSemantics(find.byKey(E2eKeys.availableEventRow(id))).label;

      // The state first, then the row's own words: the name and the class are
      // already on screen and read after it.
      expect(labelOf('aaa111'), startsWith(labels.rowUnpicked));
      expect(labelOf('aaa111'), contains('Friday Blitz'));
      expect(
        labelOf('bbb222'),
        startsWith(labels.rowBlocked(reason: labels.youthMoneyMission)),
      );

      await tester.tap(find.byKey(E2eKeys.availableEventRow('aaa111')));
      await tester.pump();

      expect(labelOf('aaa111'), startsWith(labels.rowPicked));

      handle.dispose();
    },
  );

  testWidgets('a blocked row is dimmed, says why and cannot be picked', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextAvailable = [
        availableEventFixture(
          'aaa111',
          name: 'Kids Cup',
          eventClass: .youth,
        ).copyWith(blockedReason: .youthMoneyMission),
        availableEventFixture(
          'bbb222',
          name: 'Teens Cup',
          eventClass: .youth,
        ).copyWith(blockedReason: .youthCategory),
        availableEventFixture(
          'ccc333',
          name: 'Late Cup',
        ).copyWith(blockedReason: .campaignClosed),
        availableEventFixture(
          'eee555',
          name: 'Spring Cup',
        ).copyWith(blockedReason: .eventAfterTerm),
        availableEventFixture('ddd444', name: 'Open Cup'),
      ];

    await _pump(tester, repository);

    expect(find.text('youth · money missions blocked'), findsOneWidget);
    expect(
      find.text('youth · category not carried for all ages'),
      findsOneWidget,
    );
    expect(find.text('campaign closed to new events'), findsOneWidget);
    expect(find.text("starts after the campaign's term ends"), findsOneWidget);

    final blocked = find.descendant(
      of: find.byKey(E2eKeys.availableEventRow('aaa111')),
      matching: find.byType(Opacity),
    );

    expect(tester.widget<Opacity>(blocked).opacity, lessThan(1));

    await tester.tap(find.byKey(E2eKeys.availableEventRow('aaa111')));
    await tester.pump();

    expect(find.text('Add events'), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.availableEventRow('ddd444')));
    await tester.pump();

    expect(find.text('Add 1 event'), findsOneWidget);
  });

  testWidgets('with nothing to add it says how to make an event', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository());

    expect(
      find.text('No upcoming events to add. Create one with + New event.'),
      findsOneWidget,
    );
  });

  testWidgets('submit sends the picked ids and closes the dialog', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextAvailable = [
        availableEventFixture('aaa111'),
        availableEventFixture('bbb222'),
        availableEventFixture('ccc333'),
      ];

    await _pump(tester, repository, inRoute: true);

    await tester.tap(find.byKey(E2eKeys.availableEventRow('aaa111')));
    await tester.tap(find.byKey(E2eKeys.availableEventRow('ccc333')));
    await tester.pump();
    await tester.tap(find.byKey(E2eKeys.availableEventsSubmit));
    await tester.pumpAndSettle();

    expect(repository.attached, [
      ['aaa111', 'ccc333'],
    ]);
    expect(find.text('Add your events'), findsNothing);
  });

  group('a refusal reads as a sentence and keeps the dialog open', () {
    for (final (code, status, sentence) in [
      (
        'SPONSOR_EVENT_NOT_AVAILABLE',
        409,
        'That event can no longer be added. Reload the list.',
      ),
      (
        'SPONSOR_YOUTH_MONEY_MISSION',
        409,
        "This campaign pays money for missions, so it can't back a youth event.",
      ),
      (
        'SPONSOR_YOUTH_CATEGORY',
        403,
        "NORDWING can't sponsor a youth event: its category isn't approved for all ages.",
      ),
    ]) {
      testWidgets(code, (tester) async {
        final repository = FakeSponsorRepository()
          ..nextAvailable = [availableEventFixture('aaa111')];

        await _pump(tester, repository);

        await tester.tap(find.byKey(E2eKeys.availableEventRow('aaa111')));
        await tester.pump();

        repository.failWith = DioException(
          requestOptions: RequestOptions(path: '/events'),
          response: Response<dynamic>(
            requestOptions: RequestOptions(path: '/events'),
            statusCode: status,
            data: {'error': code, 'message': 'nope'},
          ),
        );

        await tester.tap(find.byKey(E2eKeys.availableEventsSubmit));
        await tester.pumpAndSettle();

        expect(find.text(sentence), findsOneWidget);
        expect(find.text('Add your events'), findsOneWidget);
      });
    }
  });
  testWidgets('a refusal that says the list moved reads the list again and '
      'drops the picks', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextAvailable = [availableEventFixture('aaa111')];

    await _pump(tester, repository);

    await tester.tap(find.byKey(E2eKeys.availableEventRow('aaa111')));
    await tester.pump();

    repository.failAttachWith = DioException(
      requestOptions: RequestOptions(path: '/events'),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: '/events'),
        statusCode: 409,
        data: {'error': 'SPONSOR_EVENT_NOT_AVAILABLE', 'message': 'nope'},
      ),
    );

    final reads = repository.availableCalls;

    await tester.tap(find.byKey(E2eKeys.availableEventsSubmit));
    await tester.pumpAndSettle();

    expect(repository.availableCalls, reads + 1);
    expect(find.text('Add events'), findsOneWidget);
    expect(find.text('Add 1 event'), findsNothing);
  });

  testWidgets('a list that failed to load offers a retry', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextAvailable = [availableEventFixture('aaa111', name: 'Friday Blitz')]
      ..failAvailableWith = StateError('down');

    await _pump(tester, repository);

    expect(find.text('Could not load your events.'), findsOneWidget);
    expect(find.text('Friday Blitz'), findsNothing);

    repository.failAvailableWith = null;

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Friday Blitz'), findsOneWidget);
  });

  testWidgets('once fifty are picked the rest cannot be, and unpicking one '
      'frees a place', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextAvailable = [
        for (var i = 0; i < 52; i++) availableEventFixture('t${i + 1000}'),
      ];

    await _pump(tester, repository, height: 40000);

    for (var i = 0; i < 52; i++) {
      await tester.tap(find.byKey(E2eKeys.availableEventRow('t${i + 1000}')));
      await tester.pump();
    }

    expect(find.text('Add 50 events'), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.availableEventRow('t1000')));
    await tester.pump();
    await tester.tap(find.byKey(E2eKeys.availableEventRow('t1051')));
    await tester.pump();

    expect(find.text('Add 50 events'), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository, {
  double height = 1600,
  bool inRoute = false,
}) async {
  tester.view.physicalSize = Size(900, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  repository.nextCampaigns = const [
    SponsorCampaign(id: 7, name: 'Spring arenas', status: .draft),
  ];

  // Laid out at the size under test by default: on this Flutter (3.44) a
  // routed dialog is laid out against the host window rather than the view the
  // test sets. A test that checks the dialog closing itself needs the route,
  // and does not look at any measured width.
  final Widget surface = inRoute
      ? Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showAvailableEventsDialog(
                  context,
                  slug: 'nordwing',
                  campaign: repository.nextCampaigns.single,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        )
      : Scaffold(
          body: Center(
            child: SizedBox(
              width: 900,
              height: height,
              child: AvailableEventsDialog(
                slug: 'nordwing',
                campaignId: repository.nextCampaigns.single.id,
              ),
            ),
          ),
        );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: surface,
        ),
      ),
    ),
  );

  if (inRoute) {
    await tester.tap(find.text('open'));
  }

  await tester.pumpAndSettle();
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';
import 'package:playchess2earn/src/features/sponsor/application/brand_statement_controller.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_statement_block.dart';

import 'sponsor_fakes.dart';

SponsorStatementRow _row(
  int day,
  SponsorStatementKind kind,
  double amount, {
  int? id,
  int? campaignId,
  String? campaignName,
  String? tournamentId,
  String? tournamentName,
  String payer = 'm.lindqvist',
  bool isMixed = false,
}) => SponsorStatementRow(
  // The day doubles as the ledger id, so the rows stay readable; a row that
  // needs a twin of itself names its own.
  id: id ?? day,
  at: DateTime(2026, 10, day, 12),
  kind: kind,
  amount: amount,
  campaignId: campaignId,
  campaignName: campaignName,
  tournamentId: tournamentId,
  tournamentName: tournamentName,
  payer: payer,
  isMixed: isMixed,
);

final _hold = _row(
  1,
  .campaignReserved,
  -1200,
  campaignId: 7,
  campaignName: 'Spring push',
);
final _boost = _row(
  2,
  .boostEscrowed,
  -300,
  tournamentId: 'abc',
  tournamentName: 'Nordwing Open',
  isMixed: true,
);
final _back = _row(
  3,
  .campaignReleased,
  250.5,
  campaignId: 7,
  campaignName: 'Spring push',
);

/// The same movement again, a different ledger row. Two releases of one amount
/// moments apart are indistinguishable by content and are both real — which is
/// what the old page-boundary heuristic could not tell from a repeat (EG-633).
final _backAgain = _row(
  3,
  .campaignReleased,
  250.5,
  id: 31,
  campaignId: 7,
  campaignName: 'Spring push',
);

class _Saved {
  final List<({String filename, String text, String mimeType})> files = [];

  Future<void> call({
    required String filename,
    required String text,
    required String mimeType,
  }) async {
    files.add((filename: filename, text: text, mimeType: mimeType));
  }
}

const _campaigns = [
  SponsorCampaign(id: 7, name: 'Spring push', status: .live),
  SponsorCampaign(id: 8, name: 'Autumn cup', status: .draft),
];

FakeSponsorRepository _repository(List<SponsorStatementPage> pages) =>
    FakeSponsorRepository()
      ..nextCampaigns = _campaigns
      ..nextStatementPages = pages;

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository, {
  _Saved? saver,
  double width = 1000,
}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        if (saver != null) fileSaverProvider.overrideWithValue(saver.call),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: BrandStatementBlock(slug: 'nordwing'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('each row says what happened, to whom, and signs the amount', (
    tester,
  ) async {
    await _pump(
      tester,
      _repository([
        SponsorStatementPage(items: [_hold, _boost, _back]),
      ]),
    );

    expect(find.byKey(E2eKeys.brandStatement), findsOneWidget);
    expect(find.byKey(E2eKeys.brandStatementRow(0)), findsOneWidget);
    expect(find.byKey(E2eKeys.brandStatementRow(2)), findsOneWidget);
    expect(find.text('Held for the campaign (fee + missions)'), findsOneWidget);
    expect(find.text('Prize boost held in escrow'), findsOneWidget);
    expect(find.text('Released from the campaign hold'), findsOneWidget);
    expect(find.text('−1,200'), findsOneWidget);
    expect(find.text('+250.50'), findsOneWidget);
    expect(find.text('2026-10-01'), findsOneWidget);
    expect(find.text('m.lindqvist'), findsNWidgets(3));
  });

  testWidgets('an event the payer also funded is starred and footnoted', (
    tester,
  ) async {
    await _pump(
      tester,
      _repository([
        SponsorStatementPage(items: [_hold, _boost]),
      ]),
    );

    expect(find.text('Nordwing Open *'), findsOneWidget);
    expect(find.text('Spring push'), findsOneWidget);
    expect(
      find.text("* includes the payer's own money on this event"),
      findsOneWidget,
    );
  });

  testWidgets('no footnote while no row is mixed', (tester) async {
    await _pump(
      tester,
      _repository([
        SponsorStatementPage(items: [_hold]),
      ]),
    );

    expect(find.textContaining("payer's own money"), findsNothing);
  });

  testWidgets('a kind this build does not know reads as Other', (tester) async {
    await _pump(
      tester,
      _repository([
        SponsorStatementPage(items: [_row(4, .unknown, -5)]),
      ]),
    );

    expect(find.text('Other'), findsOneWidget);
  });

  testWidgets('every kind has its own label', (tester) async {
    await _pump(
      tester,
      _repository([
        SponsorStatementPage(
          items: [
            _row(1, .missionPaid, -1),
            _row(2, .feeCharged, -2),
            _row(3, .boostReleased, 3),
            _row(4, .boostPaid, -4),
          ],
        ),
      ]),
    );

    expect(find.text('Mission reward paid'), findsOneWidget);
    expect(find.text('Platform fee'), findsOneWidget);
    expect(find.text('Prize boost released'), findsOneWidget);
    expect(find.text('Prize boost paid to winners'), findsOneWidget);
  });

  testWidgets('an empty statement says no money has moved', (tester) async {
    await _pump(tester, _repository(const []));

    expect(find.text('No money has moved yet.'), findsOneWidget);
    expect(find.byKey(E2eKeys.brandStatementMore), findsNothing);
  });

  testWidgets('a failed read says so and Retry reads again', (tester) async {
    final repository = _repository([
      SponsorStatementPage(items: [_hold]),
    ])..failWith = Exception('down');

    await _pump(tester, repository);

    expect(
      find.text("Couldn't load the statement. Try again."),
      findsOneWidget,
    );

    repository.failWith = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load the statement. Try again."), findsNothing);
    expect(find.byKey(E2eKeys.brandStatementRow(0)), findsOneWidget);
  });

  testWidgets('Load more asks with the cursor it was given and appends', (
    tester,
  ) async {
    final repository = _repository([
      SponsorStatementPage(
        items: [_hold, _boost],
        hasMore: true,
        nextCursor: '1',
      ),
      SponsorStatementPage(items: [_back]),
    ]);

    await _pump(tester, repository);

    expect(repository.statementCalls.single.after, isNull);
    expect(find.byKey(E2eKeys.brandStatementRow(2)), findsNothing);

    await tester.tap(find.byKey(E2eKeys.brandStatementMore));
    await tester.pumpAndSettle();

    // The cursor the first page carried, handed straight back — the rows
    // simply append, with nothing to de-duplicate.
    expect(repository.statementCalls.last.after, '1');
    expect(find.byKey(E2eKeys.brandStatementRow(2)), findsOneWidget);
    expect(find.byKey(E2eKeys.brandStatementRow(3)), findsNothing);
    expect(find.text('Prize boost held in escrow'), findsOneWidget);
    expect(find.byKey(E2eKeys.brandStatementMore), findsNothing);
  });

  testWidgets('a Load more that fails says so and leaves the rows alone', (
    tester,
  ) async {
    // It used to restore the previous state and say nothing at all, so the
    // button looked like it had done nothing — and on a ledger that is the one
    // reading the viewer must not be left to guess at.
    final repository = _repository([
      SponsorStatementPage(
        items: [_hold, _boost],
        hasMore: true,
        nextCursor: '1',
      ),
    ])..failStatementMoreWith = Exception('502');

    await _pump(tester, repository);

    await tester.tap(find.byKey(E2eKeys.brandStatementMore));
    await tester.pumpAndSettle();

    expect(find.text(t.sponsor.brand.statement.loadMoreFailed), findsOneWidget);
    expect(find.byKey(E2eKeys.brandStatementRow(1)), findsOneWidget);
    expect(find.byKey(E2eKeys.brandStatementMore), findsOneWidget);
  });

  testWidgets('a mixed row with no name at all is not a lone asterisk', (
    tester,
  ) async {
    // Both names null is reachable: a ledger row whose campaign and tournament
    // are gone. " *" in the Where column reads as a typo.
    await _pump(
      tester,
      _repository([
        SponsorStatementPage(
          items: [_row(4, .boostEscrowed, -10, isMixed: true)],
        ),
      ]),
    );

    expect(find.text(' *'), findsNothing);
    expect(find.text('*'), findsOneWidget);
  });

  testWidgets('the campaign filter is given the whole row to sit in', (
    tester,
  ) async {
    // `isExpanded`: without it the button is as wide as its widest item, and a
    // campaign name of any length overflowed the card on a phone.
    await _pump(
      tester,
      _repository([
        SponsorStatementPage(items: [_hold]),
      ]),
      width: 390,
    );

    final filter = tester.widget<DropdownButton<int?>>(
      find.byKey(E2eKeys.brandStatementFilter),
    );

    expect(filter.isExpanded, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a movement repeated across the page boundary is kept, because '
      'it is a second movement and not a repeat', (tester) async {
    // The old heuristic dropped the longest tail of what was held that the
    // next page opened with again. Here that tail is a genuine release, and
    // dropping it took real money off a brand's statement (EG-633).
    final repository = _repository([
      SponsorStatementPage(
        items: [_hold, _back],
        hasMore: true,
        nextCursor: '1',
      ),
      SponsorStatementPage(items: [_backAgain, _boost]),
    ]);

    await _pump(tester, repository);

    expect(find.byKey(E2eKeys.brandStatementRow(1)), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.brandStatementMore));
    await tester.pumpAndSettle();

    expect(find.byKey(E2eKeys.brandStatementRow(3)), findsOneWidget);
    expect(find.text('Released from the campaign hold'), findsNWidgets(2));
  });

  test('leaving while Load more is in flight throws nothing and the new '
      'filter keeps its own rows', () async {
    final repository = _repository([
      SponsorStatementPage(
        items: [_hold, _boost],
        hasMore: true,
        nextCursor: '1',
      ),
      SponsorStatementPage(items: [_back]),
    ])..holdStatementMore = Completer<void>();
    final container = ProviderContainer(
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
    );
    addTearDown(container.dispose);

    final all = container.listen(
      brandStatementControllerProvider('nordwing', null),
      (_, _) {},
    );

    await container.read(
      brandStatementControllerProvider('nordwing', null).future,
    );

    final inFlight = container
        .read(brandStatementControllerProvider('nordwing', null).notifier)
        .loadMore();

    await Future<void>.delayed(Duration.zero);

    // The filter changes: the old controller is let go, a new one reads.
    all.close();
    await container.pump();

    final other = container.listen(
      brandStatementControllerProvider('nordwing', 7),
      (_, _) {},
    );

    await container.read(
      brandStatementControllerProvider('nordwing', 7).future,
    );

    repository.holdStatementMore!.complete();
    await inFlight;

    expect(other.read().requireValue.rows, hasLength(2));
  });

  test('a CSV that arrives after the screen was left is still saved', () async {
    final repository = _repository(const [SponsorStatementPage()])
      ..holdCsv = Completer<void>()
      ..nextStatementCsv = 'a,b';
    final saver = _Saved();
    final container = ProviderContainer(
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        fileSaverProvider.overrideWithValue(saver.call),
      ],
    );
    addTearDown(container.dispose);

    final subscription = container.listen(
      brandStatementControllerProvider('nordwing', null),
      (_, _) {},
    );

    await container.read(
      brandStatementControllerProvider('nordwing', null).future,
    );

    final inFlight = container
        .read(brandStatementControllerProvider('nordwing', null).notifier)
        .downloadCsv();

    await Future<void>.delayed(Duration.zero);
    subscription.close();
    await container.pump();

    repository.holdCsv!.complete();
    await inFlight;

    expect(saver.files.single.text, 'a,b');
  });

  testWidgets('choosing a campaign reads the statement again for it', (
    tester,
  ) async {
    final repository = _repository([
      SponsorStatementPage(items: [_hold, _boost]),
    ]);

    await _pump(tester, repository);

    expect(repository.statementCalls.last.campaignId, isNull);

    await tester.tap(find.byKey(E2eKeys.brandStatementFilter));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spring push').last);
    await tester.pumpAndSettle();

    expect(repository.statementCalls.last, (campaignId: 7, after: null));
  });

  testWidgets('Download CSV saves the server text under the brand filename', (
    tester,
  ) async {
    final saver = _Saved();
    final repository = _repository([
      SponsorStatementPage(items: [_hold]),
    ])..nextStatementCsv = 'at,kind\n2026-10-01T10:00:00Z,CAMPAIGN_RESERVED\n';

    await _pump(tester, repository, saver: saver);
    await tester.tap(find.byKey(E2eKeys.brandStatementCsv));
    await tester.pumpAndSettle();

    expect(repository.csvCalls, [null]);
    expect(saver.files, hasLength(1));
    expect(saver.files.single.filename, 'nordwing-statement.csv');
    expect(saver.files.single.text, repository.nextStatementCsv);
    expect(saver.files.single.mimeType, 'text/csv');
  });

  testWidgets('with a campaign chosen the file is that campaign only', (
    tester,
  ) async {
    final saver = _Saved();
    final repository = _repository([
      SponsorStatementPage(items: [_hold]),
    ])..nextStatementCsv = 'x';

    await _pump(tester, repository, saver: saver);
    await tester.tap(find.byKey(E2eKeys.brandStatementFilter));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spring push').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(E2eKeys.brandStatementCsv));
    await tester.pumpAndSettle();

    expect(repository.csvCalls, [7]);
    expect(saver.files.single.filename, 'nordwing-statement-7.csv');
  });

  testWidgets('a download the server cut short is still saved, and says that '
      'it is not the whole statement', (tester) async {
    // The file arrives either way; what the viewer cannot see from a download
    // is that the oldest movements are missing from it (EG-633).
    final saver = _Saved();
    final repository =
        _repository([
            SponsorStatementPage(items: [_hold]),
          ])
          ..nextStatementCsv = 'at,kind\r\n'
          ..isStatementCsvTruncated = true;

    await _pump(tester, repository, saver: saver);
    await tester.tap(find.byKey(E2eKeys.brandStatementCsv));
    await tester.pumpAndSettle();

    expect(saver.files.single.text, 'at,kind\r\n');
    expect(
      find.text(t.sponsor.brand.statement.downloadTruncated),
      findsOneWidget,
    );
  });

  testWidgets('a whole download says nothing about a ceiling', (tester) async {
    final saver = _Saved();
    final repository = _repository([
      SponsorStatementPage(items: [_hold]),
    ])..nextStatementCsv = 'at,kind\r\n';

    await _pump(tester, repository, saver: saver);
    await tester.tap(find.byKey(E2eKeys.brandStatementCsv));
    await tester.pumpAndSettle();

    expect(saver.files, hasLength(1));
    expect(
      find.text(t.sponsor.brand.statement.downloadTruncated),
      findsNothing,
    );
  });
}

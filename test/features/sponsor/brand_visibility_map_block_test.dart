import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_visibility_map_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

import '../../support/pump_at.dart';
import 'sponsor_fakes.dart';

/// The map ends at the sponsor page, and that node is the hub: it says what a
/// brand gets from the page it points at, and the wizard where the organizer
/// attaches the brand is drawn as a placement of its own.
void main() {
  late FakeSponsorRepository repository;

  Future<void> pump(WidgetTester tester, {bool isVerified = true}) async {
    await pumpAtWidth(
      tester,
      1200,
      SingleChildScrollView(
        child: BrandVisibilityMap(
          brand: brandFixture(status: isVerified ? .verified : .pendingReview),
        ),
      ),
      scope: (shell) => ProviderScope(
        overrides: [
          sponsorRepositoryProvider.overrideWith((ref) => repository),
        ],
        child: shell,
      ),
    );

    await tester.pumpAndSettle();
  }

  Color? dotColor(WidgetTester tester, String id) {
    final dot = tester.widget<DecoratedBox>(
      find.byKey(ValueKey('visibility-event-dot-$id')),
    );

    return (dot.decoration as BoxDecoration).color;
  }

  setUp(() {
    repository = FakeSponsorRepository()
      ..nextPage = sponsorProfileFixture(
        live: [sponsorEventFixture(id: 'live1', name: 'Live arena')],
        upcoming: [sponsorEventFixture(id: 'next1', name: 'Next arena')],
        past: [sponsorEventFixture(id: 'past1', name: 'Past arena')],
      );
  });

  testWidgets('the create wizard is a placement, drawn with logo and chip', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('CREATE WIZARD — STEP 4'), findsOneWidget);
    expect(
      find.text('Attach the brand while creating an event'),
      findsOneWidget,
    );
    expect(find.text('500 to pool'), findsOneWidget);
    // The coin is the mark, never a glyph in the template.
    expect(find.textContaining('◎'), findsNothing);

    final node = find.ancestor(
      of: find.text('CREATE WIZARD — STEP 4'),
      matching: find.byType(SurfaceCard),
    );

    expect(
      find.descendant(of: node, matching: find.byType(BrandLogo)),
      findsOneWidget,
    );
  });

  testWidgets('the hub shows the verified mark and the industry', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('✓ Verified · Aviation · travel'), findsOneWidget);
  });

  testWidgets('a brand not verified yet gets no verified mark', (tester) async {
    await pump(tester, isVerified: false);

    expect(find.textContaining('✓ Verified'), findsNothing);
    expect(find.text('Aviation · travel'), findsOneWidget);
  });

  testWidgets('a brand that is not verified does not ask for its public page', (
    tester,
  ) async {
    // That page is a 404 for it, and a failed read is something a client
    // reports.
    await pump(tester, isVerified: false);

    expect(repository.pageCalls, isEmpty);
  });

  testWidgets('the hub prints three totals, each under its caption', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('24,500'), findsOneWidget);
    expect(find.byType(CoinAmount), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('8,420'), findsOneWidget);
    expect(find.text('added to pools'), findsOneWidget);
    expect(find.text('events'), findsOneWidget);
    expect(find.text('players reached'), findsOneWidget);
  });

  testWidgets('the hub lists the events, dotted live, upcoming and past', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Live arena'), findsOneWidget);
    expect(find.text('Next arena'), findsOneWidget);
    expect(find.text('Past arena'), findsOneWidget);

    expect(dotColor(tester, 'live1'), Palette.red);
    expect(dotColor(tester, 'next1'), Palette.yellow);
    expect(dotColor(tester, 'past1'), Palette.inkFaint);
  });

  testWidgets('a page that cannot be read leaves the hub bare, not wrong', (
    tester,
  ) async {
    repository.failWith = Exception('no page');

    await pump(tester);

    expect(find.text('added to pools'), findsNothing);
    expect(
      find.byKey(const ValueKey('visibility-event-dot-live1')),
      findsNothing,
    );
    // The rest of the map is still there.
    expect(find.text('CREATE WIZARD — STEP 4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the winner badge is live and previewed with the profile badge in the '
    "brand's name",
    (tester) async {
      await pump(tester);

      final node = find.ancestor(
        of: find.text('WINNER BADGE'),
        matching: find.byType(SurfaceCard),
      );

      final year = (DateTime.now().year % 100).toString().padLeft(2, '0');

      expect(
        find.descendant(of: node, matching: find.text('live')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: node, matching: find.byType(WinnerBadge)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: node,
          matching: find.text("NORDWING Champion '$year"),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .getSize(
              find.descendant(of: node, matching: find.byType(WinnerBadge)),
            )
            .height,
        greaterThan(16),
      );
    },
  );

  testWidgets('the board watermark is the one placement still planned', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('planned'), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('BOARD WATERMARK'),
          matching: find.byType(SurfaceCard),
        ),
        matching: find.text('planned'),
      ),
      findsOneWidget,
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_brand_register.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_steps.dart';

import '../../support/pump_at.dart';
import '../sponsor/sponsor_fakes.dart';

/// An organizer with no verified brand ready is not stuck on step 4: they can
/// register one right there. A brand only just registered cannot fund yet, so
/// the step says so and offers the credit-only path instead of a dead end.
void main() {
  late ProviderContainer container;
  late List<BrandSummary> brands;
  late List<BuildContext> opened;

  /// What the registration dialog answers: the slug of the brand it made, and
  /// the brand list the server will now return.
  String? Function() answer = () => null;

  TournamentDraft draft() => container.read(tournamentCreateControllerProvider);

  BrandSummary registered(SponsorStatus status) => BrandSummary(
    id: 77,
    slug: 'zenith',
    name: 'Zenith',
    accent: '#5b6cf0',
    status: status,
    myRole: .owner,
    canSpend: status.canSpend,
  );

  Future<void> pump(WidgetTester tester) async {
    opened = [];
    brands = [brandSummaryFixture()];

    container = ProviderContainer(
      overrides: [
        myBrandsProvider.overrideWith((ref) async => brands),
        wizardBrandRegisterProvider.overrideWithValue((context) async {
          opened.add(context);

          return answer();
        }),
      ],
    );

    addTearDown(container.dispose);

    await pumpAtWidth(
      tester,
      900,
      const SingleChildScrollView(child: WizardSponsorStep()),
      scope: (shell) =>
          UncontrolledProviderScope(container: container, child: shell),
    );

    await tester.pumpAndSettle();
  }

  Future<void> toggleOn(WidgetTester tester) async {
    await tester.tap(find.byType(MiniSwitch));
    await tester.pumpAndSettle();
  }

  /// Registers [status]'s brand through the link.
  Future<void> register(WidgetTester tester, SponsorStatus status) async {
    answer = () {
      brands = [...brands, registered(status)];

      return 'zenith';
    };

    await tester.tap(find.text('Register a new brand'));
    await tester.pumpAndSettle();
  }

  testWidgets('the link is offered once the event has a sponsor', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Register a new brand'), findsNothing);

    await toggleOn(tester);

    expect(find.text('Register a new brand'), findsOneWidget);
  });

  testWidgets('the link opens the registration dialog', (tester) async {
    await pump(tester);
    await toggleOn(tester);

    answer = () => null;

    await tester.tap(find.text('Register a new brand'));
    await tester.pumpAndSettle();

    expect(opened, hasLength(1));
  });

  testWidgets('a dismissed dialog changes nothing', (tester) async {
    await pump(tester);
    await toggleOn(tester);

    answer = () => null;

    await tester.tap(find.text('Register a new brand'));
    await tester.pumpAndSettle();

    expect(draft().sponsorId, 42);
    expect(find.text('Use credit-only'), findsNothing);
  });

  testWidgets('a brand still in review is shown with its status', (
    tester,
  ) async {
    await pump(tester);
    await toggleOn(tester);
    await register(tester, .pendingReview);

    // Once on its picker chip, once in the notice beside its status.
    expect(find.text('Zenith'), findsNWidgets(2));
    expect(find.text('Pending review'), findsOneWidget);
    expect(
      find.text(
        "Zenith isn't verified yet, so it can't fund this event. You can "
        'still credit it: the name and colour go on the event, and no money '
        'moves.',
      ),
      findsOneWidget,
    );
    expect(find.text('Use credit-only'), findsOneWidget);
    // It was not attached behind the organizer's back.
    expect(draft().sponsorId, 42);
  });

  testWidgets('a draft brand says Draft', (tester) async {
    await pump(tester);
    await toggleOn(tester);
    await register(tester, .draft);

    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('Pending review'), findsNothing);
  });

  testWidgets('credit-only fills the free-text path with the name and accent', (
    tester,
  ) async {
    await pump(tester);
    await toggleOn(tester);
    await register(tester, .pendingReview);

    await tester.tap(find.text('Use credit-only'));
    await tester.pumpAndSettle();

    expect(draft().sponsorId, isNull);
    expect(draft().sponsorName, 'Zenith');
    expect(draft().sponsorAccent, '#5b6cf0');
    expect(draft().sponsorAmount, 0);

    // The free-text field now carries the name.
    expect(find.widgetWithText(TextFormField, 'Zenith'), findsOneWidget);
    expect(find.text('Use credit-only'), findsNothing);
  });

  testWidgets('a verified brand is selected like any other', (tester) async {
    await pump(tester);
    await toggleOn(tester);
    await register(tester, .verified);

    expect(draft().sponsorId, 77);
    expect(draft().sponsorName, 'Zenith');
    expect(find.text('Use credit-only'), findsNothing);
    expect(find.textContaining("isn't verified yet"), findsNothing);
  });

  testWidgets('picking another brand drops the notice', (tester) async {
    await pump(tester);
    await toggleOn(tester);
    await register(tester, .pendingReview);

    expect(find.text('Use credit-only'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey(42)));
    await tester.pumpAndSettle();

    expect(find.text('Use credit-only'), findsNothing);
    expect(draft().sponsorId, 42);
  });
}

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
import 'package:playchess2earn/src/features/sponsor/presentation/pages/brands_page.dart';

import 'sponsor_fakes.dart';

/// `/brand?package=series`: the package chosen on /sponsors, carried into the
/// brand workspace. Whatever brands the visitor has, the page walks them to the
/// new-campaign dialog for that package instead of leaving them to find it.
void main() {
  testWidgets('no brand yet: register one, then open the campaign dialog', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository(), package: 'series');

    // The register dialog is up by itself.
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Brand name'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'NORDWING');
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    // And the campaign dialog follows it, on the brand just made.
    expect(find.text('New campaign'), findsOneWidget);
    expect(find.byKey(E2eKeys.campaignPackageChip), findsOneWidget);
    expect(find.text('Brand name'), findsNothing);
  });

  testWidgets('one brand: straight to the campaign dialog', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextMyBrands = [brandSummaryFixture()];

    await _pump(tester, repository, package: 'series');

    expect(find.text('New campaign'), findsOneWidget);
    expect(find.text('Series Partner · from ◎2,500 · 30 days'), findsOneWidget);
    expect(find.text('Brand name'), findsNothing);
  });

  testWidgets('one brand: saving the campaign opens it', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextMyBrands = [brandSummaryFixture()];

    final router = await _pump(tester, repository, package: 'series');

    await tester.enterText(find.byType(TextField).first, 'Autumn series');
    await tester.enterText(find.byType(TextFormField).first, '2500');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.lastCampaignWrite!.packageId, 'series');
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/brand/nordwing/campaigns/1',
    );
  });

  testWidgets('several brands: pick one, then the campaign dialog', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextMyBrands = [
        brandSummaryFixture(),
        brandSummaryFixture(slug: 'kestrel', name: 'KESTREL'),
      ];

    final router = await _pump(tester, repository, package: 'series');

    // Nothing opens by itself: which brand pays is the visitor's call.
    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(find.text('KESTREL'));
    await tester.pumpAndSettle();

    expect(find.text('New campaign'), findsOneWidget);
    // Picking for a package does not take the visitor off the picker.
    expect(router.routerDelegate.currentConfiguration.uri.path, '/brand');

    await tester.enterText(find.byType(TextField).first, 'Autumn series');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/brand/kestrel/campaigns/1',
    );
  });

  testWidgets('a package id that is not sold self-serve opens the plain page', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextMyBrands = [brandSummaryFixture()];

    for (final id in ['title', 'no-such-package']) {
      await _pump(tester, repository, package: id);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('NORDWING'), findsOneWidget);
    }
  });

  testWidgets('a viewer who cannot spend is not taken to the dialog', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextMyBrands = [brandSummaryFixture(myRole: .analyst)];

    final router = await _pump(tester, repository, package: 'series');

    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(find.text('NORDWING'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/brand/nordwing',
    );
  });

  testWidgets('a refused save in the dialog shows the server sentence', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextMyBrands = [brandSummaryFixture()];

    await _pump(tester, repository, package: 'series');

    repository.failWith = DioException(
      requestOptions: RequestOptions(path: '/campaigns'),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: '/campaigns'),
        statusCode: 400,
        data: {'message': 'That package is not sold self-serve'},
      ),
    );

    await tester.enterText(find.byType(TextField).first, 'Autumn series');
    await tester.enterText(find.byType(TextFormField).first, '2500');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('That package is not sold self-serve'), findsOneWidget);
  });

  testWidgets('without a package nothing opens, and a tap opens the brand', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextMyBrands = [brandSummaryFixture()];

    final router = await _pump(tester, repository);

    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(find.text('NORDWING'));
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/brand/nordwing',
    );
  });

  testWidgets('dismissing the dialog leaves the visitor on the brands', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextMyBrands = [brandSummaryFixture()];

    final router = await _pump(tester, repository, package: 'series');

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/brand');
    expect(find.text('NORDWING'), findsOneWidget);
  });
}

Future<GoRouter> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository, {
  String? package,
}) async {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  repository.nextPackages = sponsorPackagesFixture();

  final router = GoRouter(
    initialLocation: '/brand',
    routes: [
      GoRoute(
        path: '/brand',
        builder: (_, _) => Scaffold(body: BrandsPage(package: package)),
      ),
      GoRoute(
        path: '/brand/:slug',
        builder: (_, _) => const Scaffold(body: Text('the brand page')),
      ),
      GoRoute(
        path: '/brand/:slug/campaigns/:campaignId',
        builder: (_, _) => const Scaffold(body: Text('the campaign page')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        // The list is read through the signed-in user; the page under test
        // only needs its answer.
        myBrandsProvider.overrideWith((ref) async => repository.nextMyBrands),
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

  return router;
}

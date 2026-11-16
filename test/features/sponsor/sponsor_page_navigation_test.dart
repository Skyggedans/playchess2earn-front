import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/breadcrumbs.dart';
import 'package:playchess2earn/src/features/messages/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_hero_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/sponsor_page.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'sponsor_fakes.dart';

/// The page under a router whose other destinations just say where they are,
/// so a tap is asserted by where it lands rather than by what it called.
Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository, {
  User? viewer,
}) async {
  tester.view.physicalSize = const Size(1400, 3400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/sponsor/nordwing',
    routes: [
      GoRoute(
        path: '/sponsor/:slug',
        builder: (context, state) =>
            Scaffold(body: SponsorPage(slug: state.pathParameters['slug']!)),
      ),
      GoRoute(
        path: '/brand/:slug/launch',
        builder: (context, state) =>
            Text('launch:${state.pathParameters['slug']}'),
      ),
      GoRoute(path: '/tournaments', builder: (_, _) => const Text('hub')),
      GoRoute(path: '/sponsors', builder: (_, _) => const Text('directory')),
      GoRoute(
        path: '/signin',
        builder: (context, state) =>
            Text('signin:${state.uri.queryParameters['from']}'),
      ),
      GoRoute(
        path: '/@:nickname',
        builder: (context, state) =>
            Text('profile:${state.pathParameters['nickname']}'),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        currentUserProvider.overrideWith((ref) async => viewer),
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

const _stranger = User(id: 7, nickname: 'e2eWhite');
const _theirOwnPage = User(id: 152, nickname: 'm.lindqvist');

void main() {
  testWidgets('a guest\'s Message comes back to this page after sign-in', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository());
    await tester.tap(find.byKey(E2eKeys.sponsorPersonMessage));
    await tester.pumpAndSettle();

    expect(find.text('signin:/sponsor/nordwing'), findsOneWidget);
  });

  testWidgets('a signed-in stranger is offered a conversation, not a launch', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository(), viewer: _stranger);

    expect(
      tester.widget<MessageButton>(find.byKey(E2eKeys.sponsorPersonMessage)),
      isA<MessageButton>().having((button) => button.userId, 'userId', 152),
    );
    expect(find.byKey(E2eKeys.sponsorPersonCreateTournament), findsNothing);
  });

  testWidgets('a finance member\'s Create tournament opens the launch', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextMyBrands = [brandSummaryFixture(myRole: SponsorRole.finance)];

    await _pump(tester, repository, viewer: _stranger);
    await tester.tap(find.byKey(E2eKeys.sponsorPersonCreateTournament));
    await tester.pumpAndSettle();

    expect(find.text('launch:nordwing'), findsOneWidget);
  });

  testWidgets('the person on their own page may launch but not message', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextMyBrands = [brandSummaryFixture()];

    await _pump(tester, repository, viewer: _theirOwnPage);

    expect(find.byKey(E2eKeys.sponsorPersonMessage), findsNothing);
    expect(find.byKey(E2eKeys.sponsorPersonCreateTournament), findsOneWidget);
  });

  testWidgets('tapping the person opens their profile', (tester) async {
    await _pump(tester, FakeSponsorRepository());
    await tester.tap(find.text('@m.lindqvist'));
    await tester.pumpAndSettle();

    expect(find.text('profile:m.lindqvist'), findsOneWidget);
  });

  testWidgets('the page must open on its trail: Tournaments / Sponsors / '
      'the brand', (tester) async {
    await _pump(tester, FakeSponsorRepository());

    final trail = find.byType(Breadcrumbs);

    expect(trail, findsOneWidget);

    for (final label in const ['Tournaments', 'Sponsors', 'NORDWING']) {
      expect(
        find.descendant(of: trail, matching: find.text(label)),
        findsOneWidget,
        reason: '$label is missing from the trail',
      );
    }

    // Above the brand hero, not under it.
    expect(
      tester.getRect(trail).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(BrandHeroBlock)).top),
    );
  });

  testWidgets('the trail must lead back to the tournaments hub', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository());
    await tester.tap(
      find.descendant(
        of: find.byType(Breadcrumbs),
        matching: find.text('Tournaments'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('hub'), findsOneWidget);
  });

  testWidgets('the trail must lead to the brand directory', (tester) async {
    await _pump(tester, FakeSponsorRepository());
    await tester.tap(
      find.descendant(
        of: find.byType(Breadcrumbs),
        matching: find.text('Sponsors'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('directory'), findsOneWidget);
  });
}

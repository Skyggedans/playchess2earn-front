import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_winner_badge.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_header.dart';

import 'profile_fixtures.dart';

final _champion = UserWinnerBadge(
  sponsorId: 3,
  sponsorSlug: 'nordwing',
  sponsorName: 'NORDWING',
  accent: '#c9d645',
  place: 1,
  wonAt: DateTime(2026, 6, 14, 18),
);

/// The sponsor's winner badge on a winner's profile (EG-763): the amber pill
/// the sponsor mockup draws under the nickname ("Winner profile badge",
/// design/sponsor-promo.jsx), linking back to the brand's page.
Future<void> _pump(
  WidgetTester tester, {
  List<UserWinnerBadge>? winnerBadges,
  double width = 1400,
  List<String>? visited,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: SingleChildScrollView(
            child: ProfileHeader(
              user: profileUserFixture(name: 'dr_caro_kann'),
              userId: 7,
              isOwn: true,
              onReputationTap: () {},
              winnerBadges: winnerBadges,
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/sponsor/:slug',
        builder: (context, state) {
          visited?.add(state.uri.path);

          return const Scaffold(body: Text('brand page'));
        },
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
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

  await tester.pump();
}

void main() {
  final status = t.user.profile.status;

  testWidgets('a sponsored event\'s champion must carry the brand\'s '
      'champion badge under their nickname, drawn at a readable size', (
    tester,
  ) async {
    await _pump(tester, winnerBadges: [_champion]);

    final label = find.text(
      status.winnerBadgeChampion(brand: 'NORDWING', year: '26'),
    );

    expect(label, findsOneWidget);

    final size = tester.getSize(find.byType(WinnerBadge));
    final nickname = tester.getRect(find.text('dr_caro_kann'));
    final pill = tester.getRect(find.byType(WinnerBadge));

    expect(size.height, greaterThanOrEqualTo(18));
    expect(size.width, greaterThan(size.height * 3));
    expect(pill.top, greaterThanOrEqualTo(nickname.bottom));
    expect(
      find.descendant(
        of: find.byType(WinnerBadge),
        matching: find.byIcon(Icons.emoji_events_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a place below the first must name the place it took', (
    tester,
  ) async {
    await _pump(tester, winnerBadges: [_champion.copyWith(place: 2)]);

    expect(
      find.text(
        status.winnerBadgePlace(brand: 'NORDWING', place: 2, year: '26'),
      ),
      findsOneWidget,
    );
    expect(
      find.text(status.winnerBadgeChampion(brand: 'NORDWING', year: '26')),
      findsNothing,
    );
  });

  testWidgets('every badge the profile carries must be drawn', (tester) async {
    await _pump(
      tester,
      winnerBadges: [
        _champion,
        _champion.copyWith(place: 3, wonAt: DateTime(2025, 9, 2)),
      ],
    );

    expect(find.byType(WinnerBadge), findsNWidgets(2));
    expect(
      find.text(
        status.winnerBadgePlace(brand: 'NORDWING', place: 3, year: '25'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('on a phone the badge must still be drawn whole', (tester) async {
    await _pump(tester, winnerBadges: [_champion], width: 390);

    final size = tester.getSize(find.byType(WinnerBadge));

    expect(size.height, greaterThanOrEqualTo(18));
    expect(size.width, greaterThan(size.height * 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap on the badge must open the brand\'s page', (tester) async {
    final visited = <String>[];

    await _pump(tester, winnerBadges: [_champion], visited: visited);

    await tester.tap(find.byType(WinnerBadge));
    await tester.pumpAndSettle();

    expect(visited, ['/sponsor/nordwing']);
  });

  testWidgets('a profile with no badge — or from a server before EG-763 — '
      'must draw none', (tester) async {
    await _pump(tester);

    expect(find.byType(WinnerBadge), findsNothing);

    await _pump(tester, winnerBadges: const []);

    expect(find.byType(WinnerBadge), findsNothing);
  });
}

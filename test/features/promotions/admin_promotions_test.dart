import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/promotions/application/promotions_providers.dart';
import 'package:playchess2earn/src/features/promotions/data/mappers/promotion_mapper.dart';
import 'package:playchess2earn/src/features/promotions/data/models/admin_promotion_models.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/integration/pages.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'promotion_fakes.dart';

final _t = AppLocale.en.buildSync().promotions.admin;

AdminPromotionCampaign _campaign({int id = 1, String status = 'DRAFT'}) =>
    adminPromotionToEntity(
      AdminPromotionCampaignModel.fromJson({
        ...detailJson(),
        'id': id,
        'status': status,
        'eligibility': {'minGames': 50, 'gameKind': 'RATED', 'minMoves': 10},
        'attempts': {'pawnsOnEligibility': 3, 'dailyCap': 3},
        'prizes': [
          {'tier': 'GIFT', 'kind': 'CASH', 'amountUsd': 0.25},
          {'tier': 'KING', 'kind': 'CASH', 'amountUsd': 500.0, 'issueCap': 1},
        ],
        'pawnPromotion': {
          'steps': [
            for (final _ in Iterable<int>.generate(6))
              {'captureBps': 1000, 'giftBps': 500},
          ],
          'promotionWeights': {'KING': 1},
        },
        'budgetUsd': 1500.0,
        'budgetUsedUsd': 25.0,
        'payoutType': 'BONUS',
        'allowedCountries': <String>[],
        'blockedCountries': ['GB'],
      }),
    );

Future<void> _pump(
  WidgetTester tester, {
  required Widget page,
  FakePromotionsAdminRepository? repo,
  bool isAdmin = true,
  double width = 1440,
}) async {
  tester.view.physicalSize = Size(width, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => page),
      GoRoute(
        path: '/:rest(.*)',
        builder: (_, state) => Text('page ${state.uri.path}'),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => User(id: 1, nickname: 'root', isAdmin: isAdmin),
        ),
        promotionsAdminRepositoryProvider.overrideWithValue(
          repo ?? FakePromotionsAdminRepository(campaigns: [_campaign()]),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          builder: (_, child) => Scaffold(body: child),
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextField, label);

void main() {
  group('the guard', () {
    for (final (name, page) in [
      ('list', const AdminPromotionsPage()),
      ('new form', const AdminPromotionEditPage()),
      ('edit form', const AdminPromotionEditPage(campaignId: 1)),
    ]) {
      testWidgets(
        'a player who is not an administrator cannot open the $name',
        (tester) async {
          final repo = FakePromotionsAdminRepository(campaigns: [_campaign()]);

          await _pump(tester, page: page, repo: repo, isAdmin: false);

          expect(find.byType(NotFoundPage), findsOneWidget);
          expect(find.byKey(E2eKeys.adminPromotionSave), findsNothing);
          expect(find.byKey(E2eKeys.adminPromotionNew), findsNothing);
        },
      );
    }
  });

  group('the list', () {
    testWidgets('shows each campaign with its status, budget and actions', (
      tester,
    ) async {
      await _pump(
        tester,
        page: const AdminPromotionsPage(),
        repo: FakePromotionsAdminRepository(
          campaigns: [
            _campaign(),
            _campaign(id: 2, status: 'ACTIVE'),
          ],
        ),
      );

      expect(find.text(_t.status.draft), findsOneWidget);
      expect(find.text(_t.status.active), findsOneWidget);
      expect(
        find.text(_t.budget(used: r'$25.00', total: r'$1500.00')),
        findsNWidgets(2),
      );
      // A draft is activated, an active one closed — never the other way.
      expect(find.byKey(E2eKeys.adminPromotionActivate(1)), findsOneWidget);
      expect(find.byKey(E2eKeys.adminPromotionClose(1)), findsNothing);
      expect(find.byKey(E2eKeys.adminPromotionActivate(2)), findsNothing);
      expect(find.byKey(E2eKeys.adminPromotionClose(2)), findsOneWidget);
    });

    testWidgets('activating asks first, then activates', (tester) async {
      final repo = FakePromotionsAdminRepository(campaigns: [_campaign()]);

      await _pump(tester, page: const AdminPromotionsPage(), repo: repo);
      await _tap(tester, find.byKey(E2eKeys.adminPromotionActivate(1)));

      expect(find.text(_t.confirmActivateBody), findsOneWidget);
      expect(repo.activated, isEmpty);

      await _tap(tester, find.byKey(const ValueKey('admin-promotion-confirm')));

      expect(repo.activated, [1]);
    });

    testWidgets('the stats open in place', (tester) async {
      await _pump(tester, page: const AdminPromotionsPage());
      await _tap(tester, find.byKey(E2eKeys.adminPromotionStats(1)));

      expect(
        find.byKey(const ValueKey('admin-promotion-stats')),
        findsOneWidget,
      );
      expect(find.text(r'$1469.00'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
    });
  });

  group('the form', () {
    testWidgets('refuses an empty name without sending anything', (
      tester,
    ) async {
      final repo = FakePromotionsAdminRepository(campaigns: [_campaign()]);

      await _pump(tester, page: const AdminPromotionEditPage(), repo: repo);
      await _tap(tester, find.byKey(E2eKeys.adminPromotionSave));

      expect(repo.saved, isEmpty);
      expect(find.text(_t.form.fixErrors), findsOneWidget);
      expect(find.text(_t.form.issue.required), findsWidgets);
    });

    testWidgets('refuses odds over 100% and a bad date', (tester) async {
      final repo = FakePromotionsAdminRepository(campaigns: [_campaign()]);

      await _pump(tester, page: const AdminPromotionEditPage(), repo: repo);
      await tester.enterText(_field(_t.form.name), 'Week');
      await tester.enterText(_field(_t.form.captureOdds).first, '95');
      await _tap(tester, find.byKey(E2eKeys.adminPromotionSave));

      expect(repo.saved, isEmpty);
      expect(
        find.text(_t.form.issue.stepOddsOverTotal(step: 1)),
        findsOneWidget,
      );

      await tester.enterText(_field(_t.form.captureOdds).first, '10');
      await tester.enterText(_field(_t.form.startsAt), 'next monday');
      await _tap(tester, find.byKey(E2eKeys.adminPromotionSave));

      expect(repo.saved, isEmpty);
      expect(find.text(_t.form.badDate), findsOneWidget);
    });

    testWidgets('saves a valid draft and goes back to the list', (
      tester,
    ) async {
      final repo = FakePromotionsAdminRepository(campaigns: [_campaign()]);

      await _pump(tester, page: const AdminPromotionEditPage(), repo: repo);
      await tester.enterText(_field(_t.form.name), 'Pawn Promotion week');
      await tester.enterText(_field(_t.form.blockedCountries), 'gb');
      await _tap(tester, find.byKey(E2eKeys.adminPromotionSave));

      final draft = repo.saved.single;

      expect(draft.name, 'Pawn Promotion week');
      expect(draft.blockedCountries, ['gb']);
      expect(draft.pawnPromotion.steps, hasLength(6));
      expect(find.text('page /admin/promotions'), findsOneWidget);
    });

    testWidgets('a refusal from the server is shown in its words', (
      tester,
    ) async {
      final repo = FakePromotionsAdminRepository(
        campaigns: [_campaign()],
        saveError: const PromotionAdminException(
          statusCode: 400,
          message: 'This promotion has already ended',
        ),
      );

      await _pump(tester, page: const AdminPromotionEditPage(), repo: repo);
      await tester.enterText(_field(_t.form.name), 'Week');
      await _tap(tester, find.byKey(E2eKeys.adminPromotionSave));

      expect(
        find.text(_t.actionFailed(reason: 'This promotion has already ended')),
        findsOneWidget,
      );
    });

    testWidgets('a published campaign is read-only', (tester) async {
      await _pump(
        tester,
        page: const AdminPromotionEditPage(campaignId: 2),
        repo: FakePromotionsAdminRepository(
          campaigns: [_campaign(id: 2, status: 'ACTIVE')],
        ),
      );

      expect(
        find.byKey(const ValueKey('admin-promotion-read-only')),
        findsOneWidget,
      );
      expect(find.byKey(E2eKeys.adminPromotionSave), findsNothing);
      expect(tester.widget<TextField>(_field(_t.form.name)).enabled, isFalse);
    });

    for (final width in const <double>[1440, 390]) {
      testWidgets('the form and the list lay out without overflow at $width', (
        tester,
      ) async {
        await _pump(
          tester,
          page: const AdminPromotionEditPage(campaignId: 1),
          width: width,
        );

        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.byKey(E2eKeys.adminPromotionSave)).right,
          lessThanOrEqualTo(width),
        );

        await _pump(tester, page: const AdminPromotionsPage(), width: width);
        await _tap(tester, find.byKey(E2eKeys.adminPromotionStats(1)));

        expect(tester.takeException(), isNull);
      });
    }
  });
}

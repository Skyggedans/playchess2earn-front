import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/i18n/app_language_settings.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/promotions/application/promotions_providers.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/integration/pages.dart';
import 'package:playchess2earn/src/features/promotions/integration/widgets.dart';
import 'package:playchess2earn/src/features/promotions/presentation/widgets/rank_track.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'promotion_fakes.dart';

final _t = AppLocale.en.buildSync().promotions;

const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

/// [page] at a window [width] inside a router, so its links resolve.
Future<FakePromotionsRepository> _pump(
  WidgetTester tester, {
  required Widget page,
  FakePromotionsRepository? repo,
  double width = 1440,
  bool isSignedIn = true,
  bool isStill = false,
  Locale? locale,
}) async {
  final repository = repo ?? FakePromotionsRepository();

  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => page),
      GoRoute(
        path: '/:rest(.*)',
        builder: (_, state) => Scaffold(body: Text('page ${state.uri.path}')),
      ),
    ],
  );

  addTearDown(router.dispose);

  var counter = 0;

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => isSignedIn ? _player : null,
        ),
        promotionsRepositoryProvider.overrideWithValue(repository),
        promotionClientKeysProvider.overrideWithValue(() => 'k${++counter}'),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          locale: locale,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLanguage.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: isStill),
            child: Scaffold(body: child),
          ),
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return repository;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The drawn rank the pawn stands on, read from where the track placed it.
double _pawnTop(WidgetTester tester) =>
    tester.widget<AnimatedPositioned>(find.byKey(E2eKeys.promotionPawn)).top!;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('/promotions', () {
    testWidgets('a signed-in player sees their progress on the card', (
      tester,
    ) async {
      await _pump(
        tester,
        page: const PromotionsPage(),
        repo: FakePromotionsRepository(
          live: [summary(progress: progressJson())],
        ),
      );

      expect(find.byKey(E2eKeys.promotionCard(1)), findsOneWidget);
      expect(find.text('Pawn Promotion week'), findsOneWidget);
      expect(
        find.text(_t.progress.games(counted: 32, total: 50)),
        findsOneWidget,
      );
      expect(
        find.text(_t.progress.opponents(counted: 7, total: 10)),
        findsOneWidget,
      );
      expect(find.text(_t.progress.toQualify(n: 18)), findsOneWidget);
      expect(find.text(_t.progress.pawnsAvailable(n: 0)), findsOneWidget);
      expect(find.text(_t.progress.dailyCap(used: 0, cap: 3)), findsOneWidget);
      // Why games did not count, summed and then per reason.
      expect(find.text(_t.progress.excludedTitle(n: 6)), findsOneWidget);
      expect(find.text(_t.progress.excluded.tooShort(n: 3)), findsOneWidget);
      expect(
        find.text(_t.progress.excluded.serviceOpponent(n: 1)),
        findsOneWidget,
      );
      expect(find.textContaining(_t.period.endsIn(left: '')), findsOneWidget);

      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator).first,
      );

      expect(bar.value, closeTo(0.64, 1e-9));
    });

    testWidgets('an eligible player sees pawns and games to the next one', (
      tester,
    ) async {
      await _pump(
        tester,
        page: const PromotionsPage(),
        repo: FakePromotionsRepository(
          live: [
            summary(
              progress: progressJson(
                counted: 60,
                isEligible: true,
                pawnsAvailable: 2,
                canStart: true,
              ),
            ),
          ],
        ),
      );

      expect(find.text(_t.progress.eligible), findsOneWidget);
      expect(find.text(_t.progress.pawnsAvailable(n: 2)), findsOneWidget);
      expect(find.text(_t.progress.toNextPawn(n: 10)), findsOneWidget);
    });

    testWidgets('a guest is asked to sign in where progress would be', (
      tester,
    ) async {
      await _pump(
        tester,
        page: const PromotionsPage(),
        isSignedIn: false,
        repo: FakePromotionsRepository(live: [summary()]),
      );

      expect(find.text(_t.guest.title), findsOneWidget);
      expect(find.byKey(const ValueKey('promotion-progress')), findsNothing);
    });

    testWidgets(
      'no campaign — or no engine on the server — is an empty state',
      (tester) async {
        await _pump(tester, page: const PromotionsPage());

        expect(find.byKey(const ValueKey('promotions-empty')), findsOneWidget);
        expect(find.text(_t.empty.title), findsOneWidget);
      },
    );

    testWidgets('the lobby teaser shows the first live campaign, or nothing', (
      tester,
    ) async {
      await _pump(
        tester,
        page: const SingleChildScrollView(child: PromotionsTeaser()),
        repo: FakePromotionsRepository(
          live: [summary(progress: progressJson())],
        ),
      );

      expect(find.byKey(E2eKeys.promotionsTeaser), findsOneWidget);
      expect(find.text('Pawn Promotion week'), findsOneWidget);

      await _pump(
        tester,
        page: const SingleChildScrollView(child: PromotionsTeaser()),
      );

      expect(find.byKey(E2eKeys.promotionsTeaser), findsNothing);
    });
  });

  group('/promotions/:id', () {
    testWidgets('publishes readable odds per piece and per step', (
      tester,
    ) async {
      await _pump(
        tester,
        page: const PromotionPage(campaignId: 1),
        repo: FakePromotionsRepository(
          detail: detail(progress: progressJson()),
        ),
      );

      expect(find.text(_t.odds.title), findsOneWidget);
      expect(find.text(_t.odds.promotion(chance: '20.9%')), findsOneWidget);
      expect(find.text('12.5%'), findsOneWidget);
      expect(find.textContaining('0.81% · '), findsOneWidget);
      // A 1-in-4 790 chance stays readable instead of rounding to nothing.
      expect(
        find.text('0.021% · ${_t.odds.oneIn(n: '4,789')}'),
        findsOneWidget,
      );
      expect(find.text(_t.odds.fromTo(from: 2, to: 3)), findsOneWidget);
      expect(find.text(_t.tiers.king), findsWidgets);
      expect(find.text(r'$500.00'), findsOneWidget);
    });

    testWidgets('lists the winners as the server masked them', (tester) async {
      await _pump(
        tester,
        page: const PromotionPage(campaignId: 1),
        repo: FakePromotionsRepository(detail: detail()),
      );

      expect(find.text('Mo***v'), findsOneWidget);
      expect(find.text('winged004'), findsOneWidget);
      expect(
        find.text('${_t.tiers.king} · ${_t.winners.credits(n: 20)}'),
        findsOneWidget,
      );
      expect(find.text(r'$25.00'), findsWidgets);
    });

    testWidgets('says the rules in words, wagering and expiry included', (
      tester,
    ) async {
      await _pump(
        tester,
        page: const PromotionPage(campaignId: 1),
        repo: FakePromotionsRepository(detail: detail()),
      );

      expect(find.text(_t.rules.bonus(n: 30, multiplier: 5)), findsOneWidget);
      expect(find.text(_t.rules.server), findsOneWidget);
    });

    testWidgets('a guest gets a sign-in button instead of the board action', (
      tester,
    ) async {
      await _pump(
        tester,
        page: const PromotionPage(campaignId: 1),
        isSignedIn: false,
        repo: FakePromotionsRepository(detail: detail()),
      );

      expect(find.byKey(E2eKeys.promotionSignIn), findsOneWidget);
      expect(find.byKey(E2eKeys.promotionStartAttempt), findsNothing);
    });

    testWidgets(
      'a player short of the games cannot place a pawn, and is told why',
      (tester) async {
        final repo = FakePromotionsRepository(
          detail: detail(progress: progressJson()),
        );

        await _pump(
          tester,
          page: const PromotionPage(campaignId: 1),
          repo: repo,
        );
        await _tap(tester, find.byKey(E2eKeys.promotionStartAttempt));

        expect(repo.attemptKeys, isEmpty);
        expect(find.text(_t.play.notEligibleHint), findsOneWidget);
      },
    );

    testWidgets('an unpublished campaign is not available, not an error', (
      tester,
    ) async {
      await _pump(
        tester,
        page: const PromotionPage(campaignId: 9),
        repo: FakePromotionsRepository(
          detailError: const PromotionException(.notFound),
        ),
      );

      expect(find.byKey(const ValueKey('promotion-not-found')), findsOneWidget);
      expect(find.text(_t.notFound), findsOneWidget);
    });
  });

  group('the Pawn Promotion board', () {
    FakePromotionsRepository eligible() => FakePromotionsRepository(
      detail: detail(
        progress: progressJson(
          counted: 50,
          isEligible: true,
          pawnsAvailable: 1,
          canStart: true,
        ),
      ),
    );

    for (final isStill in [false, true]) {
      testWidgets(
        'advance, gift and capture play out${isStill ? ' with reduced motion' : ''}',
        (tester) async {
          final repo = eligible();

          repo
            ..starts.add(attempt())
            ..steps.addAll([
              stepResult(fromRank: 2),
              stepResult(fromRank: 3, outcome: 'GIFT', prizes: [giftPrize()]),
              stepResult(
                fromRank: 4,
                outcome: 'CAPTURED',
                status: 'CAPTURED',
                attemptPrizes: [giftPrize()],
              ),
            ]);

          await _pump(
            tester,
            page: const PromotionPage(campaignId: 1),
            repo: repo,
            isStill: isStill,
          );

          final rank2 = _pawnTop(tester);

          await _tap(tester, find.byKey(E2eKeys.promotionStartAttempt));

          expect(find.byKey(E2eKeys.promotionAdvance), findsOneWidget);
          expect(repo.attemptKeys, ['k1']);

          await _tap(tester, find.byKey(E2eKeys.promotionAdvance));

          expect(find.text(_t.play.advanced(n: 3)), findsOneWidget);
          expect(_pawnTop(tester), lessThan(rank2));

          await _tap(tester, find.byKey(E2eKeys.promotionAdvance));

          expect(
            find.text(_t.play.gift(prize: r'$0.25', n: 4)),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('promotion-gift-chip')),
            findsOneWidget,
          );

          await _tap(tester, find.byKey(E2eKeys.promotionAdvance));

          expect(find.text(_t.play.captured(n: 4)), findsOneWidget);
          expect(find.text(_t.play.capturedSummary(n: 1)), findsOneWidget);
          expect(find.byKey(E2eKeys.promotionAdvance), findsNothing);
          expect(find.byKey(E2eKeys.promotionPlayAgain), findsOneWidget);
          expect(repo.stepKeys, ['k2', 'k3', 'k4']);
          expect(find.byType(RankTrack), findsOneWidget);
        },
      );
    }

    testWidgets('with reduced motion nothing is left animating', (
      tester,
    ) async {
      final repo = eligible();

      repo
        ..starts.add(attempt())
        ..steps.add(stepResult(fromRank: 2));

      await _pump(
        tester,
        page: const PromotionPage(campaignId: 1),
        repo: repo,
        isStill: true,
      );

      await _tap(tester, find.byKey(E2eKeys.promotionStartAttempt));
      await tester.tap(find.byKey(E2eKeys.promotionAdvance));
      await tester.pump();
      await tester.pump();

      // The pawn is already where it ends up: nothing was left to tween.
      final drawn = tester.getRect(find.byKey(E2eKeys.promotionPawn));

      await tester.pumpAndSettle();

      expect(tester.getRect(find.byKey(E2eKeys.promotionPawn)), drawn);
      expect(find.text(_t.play.advanced(n: 3)), findsOneWidget);
    });

    testWidgets('with motion the pawn climbs over time', (tester) async {
      final repo = eligible();

      repo
        ..starts.add(attempt())
        ..steps.add(stepResult(fromRank: 2));

      await _pump(tester, page: const PromotionPage(campaignId: 1), repo: repo);
      await _tap(tester, find.byKey(E2eKeys.promotionStartAttempt));
      await tester.tap(find.byKey(E2eKeys.promotionAdvance));
      await tester.pump();
      await tester.pump();

      final early = tester.getRect(find.byKey(E2eKeys.promotionPawn));

      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byKey(E2eKeys.promotionPawn)).top,
        lessThan(early.top),
      );
    });

    testWidgets('a promotion reveals the piece and its cash terms', (
      tester,
    ) async {
      final repo = eligible();

      repo
        ..starts.add(attempt(rank: 7))
        ..steps.add(
          stepResult(
            fromRank: 7,
            status: 'PROMOTED',
            promotedTier: 'QUEEN',
            prizes: [
              {
                'tier': 'QUEEN',
                'kind': 'CASH',
                'amountUsd': 25.0,
                'credits': null,
                'fallbackReason': null,
                'bonusGrantId': 4,
              },
            ],
          ),
        );

      await _pump(tester, page: const PromotionPage(campaignId: 1), repo: repo);
      await _tap(tester, find.byKey(E2eKeys.promotionStartAttempt));
      await _tap(tester, find.byKey(E2eKeys.promotionAdvance));

      expect(
        find.text(_t.play.promoted(piece: _t.tiers.queen)),
        findsOneWidget,
      );
      expect(find.text(_t.prize.cash(amount: r'$25.00')), findsOneWidget);
      expect(
        find.text(_t.prize.cashTerms(n: 30, multiplier: 5)),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('promotion-piece-promoted-queen')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('promotion-king-confetti')),
        findsNothing,
      );
    });

    testWidgets('a King promotion celebrates; a spent tier pays credits', (
      tester,
    ) async {
      final repo = eligible();

      repo
        ..starts.add(attempt(rank: 7))
        ..steps.add(
          stepResult(
            fromRank: 7,
            status: 'PROMOTED',
            promotedTier: 'KING',
            prizes: [
              {
                'tier': 'KING',
                'kind': 'AI_CREDITS',
                'amountUsd': 0,
                'credits': 20,
                'fallbackReason': 'TIER_CAP',
                'bonusGrantId': null,
              },
            ],
          ),
        );

      await _pump(tester, page: const PromotionPage(campaignId: 1), repo: repo);
      await _tap(tester, find.byKey(E2eKeys.promotionStartAttempt));
      await tester.tap(find.byKey(E2eKeys.promotionAdvance));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.byKey(const ValueKey('promotion-king-confetti')),
        findsOneWidget,
      );

      await tester.pumpAndSettle();

      expect(find.text(_t.play.kingPromoted), findsOneWidget);
      expect(find.text(_t.prize.credits(n: 20)), findsOneWidget);
      expect(find.text(_t.prize.creditsBecauseCap), findsOneWidget);
    });

    testWidgets('a King promotion with reduced motion has no confetti', (
      tester,
    ) async {
      final repo = eligible();

      repo
        ..starts.add(attempt(rank: 7))
        ..steps.add(
          stepResult(fromRank: 7, status: 'PROMOTED', promotedTier: 'KING'),
        );

      await _pump(
        tester,
        page: const PromotionPage(campaignId: 1),
        repo: repo,
        isStill: true,
      );
      await _tap(tester, find.byKey(E2eKeys.promotionStartAttempt));
      await _tap(tester, find.byKey(E2eKeys.promotionAdvance));

      expect(find.text(_t.play.kingPromoted), findsOneWidget);
      expect(
        find.byKey(const ValueKey('promotion-king-confetti')),
        findsNothing,
      );
    });

    final refusals = <(PromotionRefusal, String)>[
      (.notLive, _t.refusal.notLive),
      (.notEligible, _t.refusal.notEligible),
      (.noPawns, _t.refusal.noPawns),
      (.dailyCap, _t.refusal.dailyCap),
      (.regionExcluded, _t.refusal.regionExcluded),
      (.attemptFinished, _t.refusal.attemptFinished),
      (.timeout, _t.refusal.timeout),
      (.selfExcluded, _t.refusal.selfExcluded),
      (.geoBlocked, _t.refusal.geoBlocked),
      (.geoFreePlayOnly, _t.refusal.geoFreePlayOnly),
      (.accountLocked, _t.refusal.accountLocked),
      (.failed, _t.refusal.failed),
    ];

    test('every refusal reads as its own sentence', () {
      final texts = PromotionRefusal.values.map((refusal) {
        final pair = refusals.where((entry) => entry.$1 == refusal);

        return pair.isEmpty ? refusal.name : pair.single.$2;
      }).toSet();

      expect(texts, hasLength(PromotionRefusal.values.length));
    });

    for (final (refusal, text) in refusals) {
      testWidgets('a ${refusal.name} refusal is said in words', (tester) async {
        final repo = eligible();

        repo.starts.add(PromotionException(refusal));

        await _pump(
          tester,
          page: const PromotionPage(campaignId: 1),
          repo: repo,
        );
        await _tap(tester, find.byKey(E2eKeys.promotionStartAttempt));

        expect(find.text(text), findsOneWidget);
      });
    }
  });

  group('layout', () {
    for (final width in const <double>[1440, 390]) {
      testWidgets('the promotion page lays out without overflow at $width', (
        tester,
      ) async {
        final repo = FakePromotionsRepository(
          detail: detail(
            progress: progressJson(
              counted: 50,
              isEligible: true,
              pawnsAvailable: 1,
              canStart: true,
            ),
          ),
        );

        repo
          ..starts.add(attempt())
          ..steps.add(
            stepResult(fromRank: 2, outcome: 'GIFT', prizes: [giftPrize()]),
          );

        await _pump(
          tester,
          page: const PromotionPage(campaignId: 1),
          repo: repo,
          width: width,
        );
        await _tap(tester, find.byKey(E2eKeys.promotionStartAttempt));
        await _tap(tester, find.byKey(E2eKeys.promotionAdvance));

        expect(tester.takeException(), isNull);

        for (final finder in [
          find.byKey(E2eKeys.promotionAdvance),
          find.byKey(E2eKeys.promotionPawn),
          find.byKey(const ValueKey('promotion-odds')),
          find.byKey(const ValueKey('promotion-winners')),
        ]) {
          final rect = tester.getRect(finder);

          expect(rect.width, greaterThan(0));
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(width));
        }
      });

      testWidgets(
        'the list and the teaser lay out without overflow at $width',
        (tester) async {
          await _pump(
            tester,
            page: const PromotionsPage(),
            width: width,
            repo: FakePromotionsRepository(
              live: [
                summary(progress: progressJson()),
                summary(),
              ],
            ),
          );

          expect(tester.takeException(), isNull);

          await _pump(
            tester,
            page: const SingleChildScrollView(child: PromotionsTeaser()),
            width: width,
            repo: FakePromotionsRepository(
              live: [summary(progress: progressJson())],
            ),
          );

          expect(tester.takeException(), isNull);
          expect(
            tester.getRect(find.byKey(E2eKeys.promotionsTeaser)).right,
            lessThanOrEqualTo(width),
          );
        },
      );
    }
  });

  group('right to left', () {
    setUpAll(LocaleSettings.instance.loadAllLocales);

    tearDown(() async {
      await applyAppLanguage(.en);
    });

    for (final width in const <double>[1440, 390]) {
      testWidgets(
        'the promotion page reads right to left in Arabic at $width',
        (tester) async {
          await tester.runAsync(() => applyAppLanguage(.ar));

          await _pump(
            tester,
            page: const PromotionPage(campaignId: 1),
            width: width,
            locale: const Locale('ar'),
            repo: FakePromotionsRepository(
              detail: detail(progress: progressJson()),
            ),
          );

          expect(tester.takeException(), isNull);
          expect(
            Directionality.of(tester.element(find.byType(PromotionPage))),
            TextDirection.rtl,
          );
          // Translated, not English left behind.
          expect(find.text(_t.odds.title), findsNothing);
          expect(find.text(_t.play.title), findsNothing);
        },
      );
    }
  });
}

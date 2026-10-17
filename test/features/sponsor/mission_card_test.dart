import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/mission_card_block.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

import 'sponsor_fakes.dart';

/// The player's card, and the four rules it is easy to get wrong.
///
/// An exhausted mission says "ended" rather than offering a dead button; a
/// player with nothing to earn sees no card at all; the escrow meter shows a
/// real, finite number; and the footer says in words that missions never pay
/// for moves or results.
void main() {
  testWidgets('a finished mission offers the reward, and collecting it pays', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .finishEvent,
          state: .claimable,
          category: 'PRESENCE',
          progress: 1,
          threshold: 1,
          rewardAmount: 2,
          fundLeft: 248,
          fundTotal: 400,
        ),
      ];

    await _pump(tester, repository);

    expect(find.text('Finish the tournament'), findsOneWidget);
    expect(
      find.textContaining('where you place never matters'),
      findsOneWidget,
    );

    await tester.tap(find.text('Claim'));
    await tester.pumpAndSettle();

    expect(repository.claimed, [1]);
  });

  for (final (isCredited, label) in [(true, 'is'), (false, 'is not')]) {
    testWidgets('a cash claim the server $label credited '
        '${isCredited ? 'toasts the balance' : 'toasts nothing'}', (
      tester,
    ) async {
      final repository = FakeSponsorRepository()
        ..nextClaims = [
          MissionClaim(
            claimId: 1,
            missionId: 10,
            template: .finishEvent,
            state: .claimable,
            category: 'PRESENCE',
            progress: 1,
            threshold: 1,
            rewardAmount: 2,
            fundLeft: 248,
            fundTotal: 400,
            credited: isCredited,
          ),
        ];

      await _pump(tester, repository);
      await tester.tap(find.text('Claim'));
      await tester.pumpAndSettle();

      // The row is paid either way: the claim happened.
      expect(repository.claimed, [1]);
      expect(find.text('Claim'), findsNothing);
      expect(
        find.text('+◎2 to your balance'),
        isCredited ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('a mission whose fund ran out says ended, never a dead button', (
    tester,
  ) async {
    // A player who taps a Claim that cannot work learns nothing except that
    // the platform is broken.
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .playGames,
          state: .active,
          category: 'PRESENCE',
          progress: 2,
          threshold: 3,
          rewardAmount: 2,
          isExhausted: true,
        ),
      ];

    await _pump(tester, repository);

    expect(find.text('Ended'), findsOneWidget);
    expect(find.text('Claim'), findsNothing);
  });

  testWidgets('an unfinished mission shows how far along it is', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .playGames,
          state: .active,
          category: 'PRESENCE',
          progress: 2,
          threshold: 3,
          rewardAmount: 2,
        ),
      ];

    await _pump(tester, repository);

    expect(find.text('Play 3 games'), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);
  });

  testWidgets('the meter shows a real, finite fund', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .finishEvent,
          state: .claimable,
          fundLeft: 248,
          fundTotal: 400,
          rewardAmount: 2,
        ),
        // Two claims on one mission describe one fund; counting it twice would
        // tell the player there is more money than there is.
        MissionClaim(
          claimId: 2,
          missionId: 10,
          template: .finishEvent,
          state: .active,
          fundLeft: 248,
          fundTotal: 400,
          rewardAmount: 2,
        ),
      ];

    await _pump(tester, repository);

    expect(find.textContaining('248 of 400 left'), findsOneWidget);
  });

  testWidgets('the fund meter and the progress bars have height', (
    tester,
  ) async {
    // Same trap as the campaign budget bar: a childless ColoredBox under a
    // Row's loose constraints is zero pixels tall and passes every test that
    // only asks whether it threw.
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .playGames,
          state: .active,
          progress: 2,
          threshold: 3,
          rewardAmount: 2,
          fundLeft: 248,
          fundTotal: 400,
        ),
      ];

    await _pump(tester, repository);

    final boxes = find
        .descendant(
          of: find.byType(MissionCardBlock),
          matching: find.byType(ColoredBox),
        )
        .evaluate()
        .map((element) => tester.getSize(find.byWidget(element.widget)))
        .where((size) => size.width > 0)
        .toList();

    expect(boxes, isNotEmpty);
    expect(boxes.every((size) => size.height > 0), isTrue);
  });

  testWidgets('a player with nothing to earn sees no card at all', (
    tester,
  ) async {
    // Not an empty card: the anti-farm rule is that a fresh account must not
    // learn what it is missing.
    await _pump(tester, FakeSponsorRepository());

    expect(find.byType(MissionCardBlock), findsOneWidget);
    expect(find.text('Sponsor missions'), findsNothing);
  });

  testWidgets('the card says in words that missions never pay for results', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .finishEvent,
          state: .claimable,
          rewardAmount: 2,
        ),
      ];

    await _pump(tester, repository);

    expect(
      find.textContaining('never pay for moves or results'),
      findsOneWidget,
    );
  });

  testWidgets('another event\'s mission stays on that event', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .finishEvent,
          state: .claimable,
          tournamentId: 'somewhere-else',
          rewardAmount: 2,
        ),
        // Campaign-wide missions have no event and belong everywhere.
        MissionClaim(
          claimId: 2,
          missionId: 11,
          template: .solvePuzzle,
          state: .active,
          progress: 0,
          threshold: 1,
          rewardAmount: 1,
        ),
      ];

    await _pump(tester, repository, tournamentId: 'tourney000001');

    expect(find.text('Finish the tournament'), findsNothing);
    expect(find.textContaining("Solve today's free puzzle"), findsOneWidget);
  });
  testWidgets('a watch mission says what it counts, and what it does not', (
    tester,
  ) async {
    // The one mission that pays for having a tab open. The copy has to be
    // exact about that or it reads as paying for watching well.
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 12,
          template: .watchMinutes,
          state: .active,
          category: 'AUDIENCE',
          progress: 4,
          threshold: 10,
          rewardAmount: 2,
          fundLeft: 60,
          fundTotal: 60,
        ),
      ];

    await _pump(tester, repository);

    expect(find.text('Watch 10 minutes of the tournament'), findsOneWidget);
    expect(find.text('Audience'), findsOneWidget);
    expect(
      find.textContaining('never what you do on the board'),
      findsOneWidget,
    );
    expect(find.text('4/10'), findsOneWidget);
  });

  testWidgets(
    'collecting cash says what reached the balance, and refreshes it',
    (tester) async {
      final repository = FakeSponsorRepository()
        ..nextClaims = const [
          MissionClaim(
            claimId: 1,
            missionId: 10,
            template: .finishEvent,
            state: .claimable,
            progress: 1,
            rewardAmount: 2,
            credited: true,
          ),
        ];
      var balanceReads = 0;

      await _pump(
        tester,
        repository,
        extraOverrides: [
          walletBalanceProvider.overrideWith((ref) async {
            balanceReads++;

            return const WalletBalance(
              availableUsd: 10,
              pendingUsd: 0,
              currency: 'USDT',
            );
          }),
        ],
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MissionCardBlock)),
      );

      container.listen(walletBalanceProvider, (_, _) {});
      await tester.pump();

      final before = balanceReads;

      await tester.tap(find.byKey(E2eKeys.missionClaim(10)).hitTestable());
      await tester.pumpAndSettle();

      expect(find.text('+◎2 to your balance'), findsOneWidget);
      // The row turns paid in place, and the button is gone.
      expect(find.byKey(E2eKeys.missionPaid(10)), findsOneWidget);
      expect(find.byKey(E2eKeys.missionClaim(10)), findsNothing);
      expect(balanceReads, greaterThan(before));
    },
  );

  testWidgets('collecting a code says the code is theirs', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .finishEvent,
          state: .claimable,
          progress: 1,
          rewardType: .promoCode,
          rewardCode: 'NORD-4821',
        ),
      ];

    await _pump(tester, repository);

    await tester.tap(find.text('Claim'));
    await tester.pumpAndSettle();

    expect(find.text('Code NORD-4821 is yours'), findsOneWidget);
    expect(find.textContaining('to your balance'), findsNothing);
  });

  testWidgets('the Claim button pulses between full and 60% opacity', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .finishEvent,
          state: .claimable,
          progress: 1,
          rewardAmount: 2,
        ),
      ];

    await _pump(tester, repository, isMotionReduced: false);

    expect(_pulseOpacity(tester, 10), 1);

    // 1.2 s is the whole cycle: down to 60% by 0.6 s, back to full by 1.2 s.
    await tester.pump(const Duration(milliseconds: 600));

    expect(_pulseOpacity(tester, 10), closeTo(0.6, 0.02));

    await tester.pump(const Duration(milliseconds: 600));

    expect(_pulseOpacity(tester, 10), closeTo(1, 0.02));
  });

  testWidgets('with animations off the Claim button does not pulse', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .finishEvent,
          state: .claimable,
          progress: 1,
          rewardAmount: 2,
        ),
      ];

    await _pump(tester, repository);
    await tester.pump(const Duration(milliseconds: 1200));

    expect(_pulseOpacity(tester, 10), 1);
    // Nothing is left animating: the frame queue is idle.
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a paid row says so, and offers no button', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .finishEvent,
          state: .paid,
          progress: 1,
          rewardAmount: 2,
        ),
      ];

    await _pump(tester, repository);

    expect(find.byKey(E2eKeys.missionPaid(10)), findsOneWidget);
    expect(find.text('✓ paid'), findsOneWidget);
    expect(find.byKey(E2eKeys.missionClaim(10)), findsNothing);
  });

  testWidgets('a paid row on an exhausted mission still says paid', (
    tester,
  ) async {
    // The fund running dry afterwards must not rewrite what the player got.
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .finishEvent,
          state: .paid,
          progress: 1,
          rewardAmount: 2,
          isExhausted: true,
        ),
      ];

    await _pump(tester, repository);

    expect(find.byKey(E2eKeys.missionPaid(10)), findsOneWidget);
    expect(find.text('✓ paid'), findsOneWidget);
    expect(find.text('Ended'), findsNothing);
  });

  testWidgets('every row and the meter carry the keys the E2E drives', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .playGames,
          state: .active,
          progress: 1,
          threshold: 3,
          rewardAmount: 2,
          fundLeft: 100,
          fundTotal: 400,
        ),
      ];

    await _pump(tester, repository);

    expect(find.byKey(E2eKeys.missionRow(10)), findsOneWidget);
    expect(find.byKey(E2eKeys.missionProgress(10)), findsOneWidget);
    expect(find.byKey(E2eKeys.missionFundMeter), findsOneWidget);
    expect(find.byKey(E2eKeys.missionClaim(10)), findsNothing);
  });

  testWidgets('a failed load says so, with a Retry that reads again', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = const [
        MissionClaim(
          claimId: 1,
          missionId: 10,
          template: .finishEvent,
          state: .claimable,
          progress: 1,
          rewardAmount: 2,
        ),
      ]
      ..failWith = Exception('down');

    await _pump(tester, repository);

    expect(find.byType(PfError), findsOneWidget);
    expect(find.text("Couldn't load your missions"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    repository.failWith = null;

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byType(PfError), findsNothing);
    expect(find.text('Finish the tournament'), findsOneWidget);
  });

  testWidgets('signed out the card renders nothing, not an error', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository(), user: null);

    expect(find.byType(PfError), findsNothing);
    expect(find.text('Sponsor missions'), findsNothing);
  });
}

double _pulseOpacity(WidgetTester tester, int missionId) {
  final fades = find
      .descendant(
        of: find.byKey(E2eKeys.missionClaim(missionId)),
        matching: find.byType(FadeTransition),
      )
      .evaluate()
      .map((element) => (element.widget as FadeTransition).opacity.value);

  return fades.fold<double>(1, (low, value) => value < low ? value : low);
}

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository, {
  String? tournamentId,
  bool isMotionReduced = true,
  User? user = const User(id: 1, nickname: 'player'),
  List<Override> extraOverrides = const [],
}) async {
  tester.view.physicalSize = const Size(500, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        // Somebody has to be signed in, or the provider short-circuits to an
        // empty list before the repository is ever asked.
        currentUserProvider.overrideWith((ref) async => user),
        ...extraOverrides,
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          // Most tests settle the page, which a pulse that never stops would
          // forbid; the ones about the pulse turn animations back on.
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: isMotionReduced),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: MissionCardBlock(tournamentId: tournamentId),
            ),
          ),
        ),
      ),
    ),
  );

  if (isMotionReduced) {
    await tester.pumpAndSettle();
  } else {
    // A pulse never settles; two frames carry the read through to the card.
    await tester.pump();
    await tester.pump();
  }
}

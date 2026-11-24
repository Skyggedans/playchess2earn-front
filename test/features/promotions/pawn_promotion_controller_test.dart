import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/promotions/application/pawn_promotion_controller.dart';
import 'package:playchess2earn/src/features/promotions/application/promotions_providers.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import 'promotion_fakes.dart';

/// The Pawn Promotion state machine (EG-815): a start places a pawn, each
/// advance draws one step the server rolled, and the attempt ends captured or
/// promoted. Client keys are what make a retry safe.
void main() {
  late FakePromotionsRepository repo;
  late ProviderContainer container;
  late int keys;

  setUp(() {
    keys = 0;
    repo = FakePromotionsRepository(detail: detail(progress: progressJson()));
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        promotionsRepositoryProvider.overrideWithValue(repo),
        promotionClientKeysProvider.overrideWithValue(() => 'key-${++keys}'),
      ],
    );
    addTearDown(container.dispose);
  });

  PawnPromotionController controller() =>
      container.read(pawnPromotionControllerProvider(1).notifier);

  PawnPromotionState state() =>
      container.read(pawnPromotionControllerProvider(1));

  // Keeps the autoDispose family alive across the awaits, as the page does.
  void listen() => container.listen(
    pawnPromotionControllerProvider(1),
    (_, _) {},
    fireImmediately: true,
  );

  test('a start places a pawn on rank 2', () async {
    listen();
    repo.starts.add(attempt());

    await controller().start();

    expect(repo.attemptKeys, ['key-1']);
    expect(state().isPlaying, isTrue);
    expect(state().rank, 2);
    expect(state().lastStep, isNull);
    expect(state().refusal, isNull);
  });

  test(
    'advance, gift, captured: the pawn climbs, collects, and is taken',
    () async {
      listen();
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

      await controller().start();
      await controller().advance();

      expect(state().rank, 3);
      expect(state().lastStep!.step.outcome, PromotionStepOutcome.advance);

      await controller().advance();

      expect(state().rank, 4);
      expect(state().lastStep!.step.outcome, PromotionStepOutcome.gift);
      expect(state().collected.single.tier, PrizeTier.gift);

      await controller().advance();

      expect(state().isFinished, isTrue);
      expect(state().isPlaying, isFalse);
      expect(state().attempt!.status, PromotionAttemptStatus.captured);
      // What the attempt picked up on the way is kept.
      expect(state().collected.single.amountUsd, 0.25);
      // A fresh key per step, never one reused for a different step.
      expect(repo.stepKeys, ['key-2', 'key-3', 'key-4']);

      // A finished pawn cannot move.
      await controller().advance();

      expect(repo.stepKeys, hasLength(3));
    },
  );

  test('the step to rank 8 promotes, and a King promotion says so', () async {
    listen();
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
              'kind': 'CASH',
              'amountUsd': 500.0,
              'credits': null,
              'fallbackReason': null,
              'bonusGrantId': 3,
            },
          ],
        ),
      );

    await controller().start();
    await controller().advance();

    expect(state().attempt!.status, PromotionAttemptStatus.promoted);
    expect(state().attempt!.promotedTier, PrizeTier.king);
    expect(state().rank, 8);
    expect(state().collected.single.bonusGrantId, 3);
  });

  test('a lost answer is retried with the same client step id', () async {
    listen();
    repo
      ..starts.add(attempt())
      ..steps.addAll([
        const PromotionException(.failed),
        stepResult(fromRank: 2),
        stepResult(fromRank: 3),
      ]);

    await controller().start();
    await controller().advance();

    expect(state().refusal, PromotionRefusal.failed);
    expect(state().rank, 2);

    await controller().advance();

    expect(state().refusal, isNull);
    expect(state().rank, 3);

    await controller().advance();

    // The retry carried the first key — the server hands back what it drew
    // and rolls nothing twice — and only the next step got a new one.
    expect(repo.stepKeys, ['key-2', 'key-2', 'key-3']);
  });

  test('a lost start is retried with the same client attempt id', () async {
    listen();
    repo.starts.addAll([const PromotionException(.failed), attempt()]);

    await controller().start();
    await controller().start();

    expect(repo.attemptKeys, ['key-1', 'key-1']);
    expect(state().isPlaying, isTrue);
  });

  test('a refusal is final: the next try is a new request', () async {
    listen();
    repo.starts.addAll([const PromotionException(.dailyCap), attempt()]);

    await controller().start();

    expect(state().refusal, PromotionRefusal.dailyCap);
    expect(state().attempt, isNull);

    await controller().start();

    expect(repo.attemptKeys, ['key-1', 'key-2']);
  });

  test('a finished attempt refreshes the progress and clears off', () async {
    listen();
    container.listen(promotionDetailProvider(1), (_, _) {});
    await container.read(promotionDetailProvider(1).future);

    repo
      ..starts.add(attempt(rank: 7))
      ..steps.add(
        stepResult(fromRank: 7, outcome: 'CAPTURED', status: 'CAPTURED'),
      );

    await controller().start();

    final readsAfterStart = repo.detailReads;

    await controller().advance();
    await container.read(promotionDetailProvider(1).future);

    expect(repo.detailReads, greaterThan(readsAfterStart));

    controller().clear();

    expect(state().attempt, isNull);
    expect(state().rank, 2);
  });
}

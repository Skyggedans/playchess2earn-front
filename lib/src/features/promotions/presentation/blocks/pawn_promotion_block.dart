import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/promotions/application/pawn_promotion_controller.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/presentation/promotion_format.dart';
import 'package:playchess2earn/src/features/promotions/presentation/widgets/king_confetti.dart';
import 'package:playchess2earn/src/features/promotions/presentation/widgets/rank_track.dart';

/// The Pawn Promotion play area (EG-815): the rank track, what the last step
/// did, everything the attempt has collected, and the one button that moves
/// the game on — place a pawn, advance it, or place the next one.
class PawnPromotionBlock extends ConsumerWidget {
  const PawnPromotionBlock({super.key, required this._detail});

  final PromotionDetail _detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.promotions.play;
    final game = ref.watch(pawnPromotionControllerProvider(_detail.id));
    final attempt = game.attempt;

    final pose = switch (attempt?.status) {
      null => PawnPose.waiting,
      .captured => PawnPose.captured,
      .promoted => PawnPose.promoted,
      _ => PawnPose.standing,
    };

    final isKing = attempt?.promotedTier == .king;

    final board = Row(
      crossAxisAlignment: .start,
      spacing: 16,
      children: [
        RankTrack(
          rank: game.rank,
          pose: pose,
          promotedTier: attempt?.promotedTier,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 12,
            children: [
              _Outcome(game: game, detail: _detail),
              if (game.collected.isNotEmpty) _Collected(prizes: game.collected),
              if (game.refusal case final refusal?)
                Text(
                  refusalText(context, refusal),
                  key: const ValueKey('promotion-refusal'),
                  style: AppText.caption.copyWith(color: Palette.caution),
                ),
              _Action(game: game, detail: _detail),
            ],
          ),
        ),
      ],
    );

    return PfCard(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          Text(t.intro, style: AppText.caption.copyWith(color: Palette.inkDim)),
          if (isKing) KingConfetti(child: board) else board,
        ],
      ),
    );
  }
}

/// What the last step did, in words, and what it paid.
class _Outcome extends StatelessWidget {
  const _Outcome({required this._game, required this._detail});

  final PawnPromotionState _game;
  final PromotionDetail _detail;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions.play;
    final attempt = _game.attempt;
    final result = _game.lastStep;

    if (attempt == null) return const SizedBox.shrink();

    if (attempt.status == .promoted) {
      final tier = attempt.promotedTier ?? .unknown;

      final prize = attempt.prizes
          .where((prize) => prize.tier == tier)
          .firstOrNull;

      return Column(
        crossAxisAlignment: .start,
        spacing: 6,
        children: [
          Text(
            tier == .king
                ? t.kingPromoted
                : t.promoted(piece: tierLabel(context, tier)),
            key: const ValueKey('promotion-outcome'),
            style: AppText.h3.copyWith(color: Palette.yellow),
          ),
          if (prize != null) PrizeDetail(prize: prize, detail: _detail),
        ],
      );
    }

    if (attempt.status == .captured) {
      final gifts = attempt.prizes.where((prize) => prize.tier == .gift);
      final rank = result?.step.fromRank ?? attempt.rank;

      return Column(
        crossAxisAlignment: .start,
        spacing: 6,
        children: [
          Text(
            t.captured(n: rank),
            key: const ValueKey('promotion-outcome'),
            style: AppText.h3.copyWith(color: Palette.redSoft),
          ),
          Text(
            t.capturedSummary(n: gifts.length),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
        ],
      );
    }

    if (result == null) {
      return Text(
        t.rank(n: attempt.rank),
        key: const ValueKey('promotion-outcome'),
        style: AppText.h3,
      );
    }

    final gift = result.prizes
        .where((prize) => prize.tier == .gift)
        .firstOrNull;
    final step = result.step;

    return Column(
      crossAxisAlignment: .start,
      spacing: 6,
      children: [
        Text(
          gift == null
              ? t.advanced(n: step.toRank)
              : t.gift(prize: prizeShort(context, gift), n: step.toRank),
          key: const ValueKey('promotion-outcome'),
          style: AppText.bodyBold,
        ),
        if (gift != null) _GiftChip(key: ValueKey(step.stepNumber), gift: gift),
        Text(
          t.audit(roll: step.roll),
          style: AppText.caption.copyWith(color: Palette.inkFaint),
        ),
      ],
    );
  }
}

/// The small reward that pops when a step picks up a gift.
class _GiftChip extends StatelessWidget {
  const _GiftChip({super.key, required this._gift});

  final PromotionPrize _gift;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      key: const ValueKey('promotion-gift-chip'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Palette.yellowFill16,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Row(
        mainAxisSize: .min,
        spacing: 6,
        children: [
          const Icon(Icons.card_giftcard, size: 14, color: Palette.yellow),
          Text(
            '+${prizeShort(context, _gift)}',
            style: AppText.captionStrong.copyWith(color: Palette.yellow),
          ),
        ],
      ),
    );

    if (MediaQuery.disableAnimationsOf(context)) return chip;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, alignment: .centerLeft, child: child),
      child: chip,
    );
  }
}

/// What one prize is worth and on what terms: a cash bonus with its wagering
/// and expiry, the AI credits a spent tier paid instead, or a trophy.
class PrizeDetail extends StatelessWidget {
  const PrizeDetail({super.key, required this._prize, required this._detail});

  final PromotionPrize _prize;
  final PromotionDetail _detail;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions.prize;
    final dim = AppText.caption.copyWith(color: Palette.inkDim);

    final (headline, terms) = switch (_prize.kind) {
      .cash => (
        t.cash(amount: promotionAmount(_prize.amountUsd)),
        _detail.wageringMultiplier > 0
            ? t.cashTerms(
                n: _detail.bonusExpiryDays,
                multiplier: _detail.wageringMultiplier,
              )
            : t.cashNoWagering,
      ),
      .aiCredits => (
        t.credits(n: _prize.credits ?? 0),
        _prize.fallbackReason == .budgetExhausted
            ? t.creditsBecauseBudget
            : t.creditsBecauseCap,
      ),
      .trophy || .unknown => (
        t.trophy,
        _prize.fallbackReason == null ? null : t.trophyFallback,
      ),
    };

    return Column(
      key: const ValueKey('promotion-prize-detail'),
      crossAxisAlignment: .start,
      spacing: 4,
      children: [
        Text(headline, style: AppText.bodyBold),
        if (terms != null) Text(terms, style: dim),
      ],
    );
  }
}

/// The gifts and the piece this attempt has collected so far.
class _Collected extends StatelessWidget {
  const _Collected({required this._prizes});

  final List<PromotionPrize> _prizes;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions.play;

    return Column(
      crossAxisAlignment: .start,
      spacing: 6,
      children: [
        Text(t.collected, style: AppText.captionStrong),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final prize in _prizes)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Palette.navy3,
                  borderRadius: AppRadii.brMd,
                  border: Border.all(color: Palette.line),
                ),
                child: Text(
                  '${tierLabel(context, prize.tier)} · '
                  '${prizeShort(context, prize)}',
                  style: AppText.caption,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// The one button that moves the game on, or why it cannot.
class _Action extends ConsumerWidget {
  const _Action({required this._game, required this._detail});

  final PawnPromotionState _game;
  final PromotionDetail _detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.promotions.play;
    final progress = _detail.progress;

    PawnPromotionController controller() =>
        ref.read(pawnPromotionControllerProvider(_detail.id).notifier);

    if (progress == null) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: GoldButton(
          key: E2eKeys.promotionSignIn,
          onPressed: () => SignInRoute(
            from: PromotionRoute(_detail.id).location,
          ).go(context),
          child: Text(context.t.promotions.guest.signIn),
        ),
      );
    }

    if (_game.isPlaying) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: GoldButton(
          key: E2eKeys.promotionAdvance,
          isBusy: _game.isBusy,
          onPressed: _game.isBusy ? null : () => controller().advance(),
          child: Text(t.advance),
        ),
      );
    }

    if (_game.isFinished) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: GhostButton(
          key: E2eKeys.promotionPlayAgain,
          onPressed: () => controller().clear(),
          child: Text(progress.pawnsAvailable > 0 ? t.playAgain : t.done),
        ),
      );
    }

    final isResuming = progress.openAttemptId != null;
    final isStartable = _detail.isLive && (progress.canStart || isResuming);

    final hint = switch (progress) {
      _ when isStartable => null,
      _ when !_detail.isLive => t.notLiveHint,
      PromotionProgress(isEligible: false) => t.notEligibleHint,
      PromotionProgress(isDailyCapReached: true) => t.dailyCapHint,
      _ => t.noPawnsHint,
    };

    return Column(
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        GoldButton(
          key: E2eKeys.promotionStartAttempt,
          isBusy: _game.isBusy,
          onPressed: isStartable && !_game.isBusy
              ? () => controller().start()
              : null,
          child: Text(isResuming ? t.resume : t.start),
        ),
        if (hint != null)
          Text(
            hint,
            key: const ValueKey('promotion-start-hint'),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
      ],
    );
  }
}

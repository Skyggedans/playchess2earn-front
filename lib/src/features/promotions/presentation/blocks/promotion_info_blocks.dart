import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';
import 'package:playchess2earn/src/features/promotions/presentation/promotion_format.dart';

/// The published odds (EG-815): per piece what it pays and the chance a pawn
/// lands on it, then per step the chance of a capture, a gift or a plain
/// advance. Every figure is the server's own, computed from the draw's
/// config.
class PromotionOddsBlock extends StatelessWidget {
  const PromotionOddsBlock({super.key, required this._detail});

  final PromotionDetail _detail;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions.odds;
    final odds = _detail.odds;
    final dim = AppText.caption.copyWith(color: Palette.inkDim);
    final head = AppText.captionStrong.copyWith(color: Palette.inkDim);

    final gift = _detail.prizes.where((line) => line.tier == .gift).firstOrNull;

    final gifts = NumberFormat.decimalPatternDigits(
      locale: appDateLocale,
      decimalDigits: 2,
    ).format(odds.expectedGifts);

    return PfCard(
      key: const ValueKey('promotion-odds'),
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          Text(
            t.promotion(chance: oddsPercent(odds.promotion)),
            style: AppText.bodyBold,
          ),
          Table(
            columnWidths: const {
              0: FlexColumnWidth(1.1),
              1: FlexColumnWidth(1.2),
              2: FlexColumnWidth(1.2),
            },
            defaultVerticalAlignment: .middle,
            children: [
              TableRow(
                children: [
                  _Cell(t.piece, style: head),
                  _Cell(t.pays, style: head),
                  _Cell(t.chance, style: head, isEnd: true),
                ],
              ),
              if (gift != null)
                TableRow(
                  children: [
                    _Cell(tierLabel(context, .gift)),
                    _Cell(_pays(context, gift.kind, gift.amountUsd)),
                    _Cell(t.expectedGifts(n: gifts), style: dim, isEnd: true),
                  ],
                ),
              for (final tier in odds.tiers)
                TableRow(
                  key: ValueKey('promotion-odds-${tier.tier.name}'),
                  children: [
                    _Cell(tierLabel(context, tier.tier)),
                    _Cell(_pays(context, tier.kind, tier.amountUsd)),
                    _Cell(
                      [
                        oddsPercent(tier.probability),
                        ?oddsOneIn(context, tier.probability),
                      ].join(' · '),
                      isEnd: true,
                    ),
                  ],
                ),
            ],
          ),
          const Divider(height: 1),
          Table(
            defaultVerticalAlignment: .middle,
            children: [
              TableRow(
                children: [
                  _Cell(t.step, style: head),
                  _Cell(t.capture, style: head, isEnd: true),
                  _Cell(t.gift, style: head, isEnd: true),
                  _Cell(t.advance, style: head, isEnd: true),
                  _Cell(t.reach, style: head, isEnd: true),
                ],
              ),
              for (final step in odds.steps)
                TableRow(
                  children: [
                    _Cell(t.fromTo(from: step.fromRank, to: step.fromRank + 1)),
                    _Cell(oddsPercent(step.capture), isEnd: true),
                    _Cell(oddsPercent(step.gift), isEnd: true),
                    _Cell(oddsPercent(step.advance), isEnd: true),
                    _Cell(oddsPercent(step.reach), isEnd: true),
                  ],
                ),
            ],
          ),
          Text(t.note, style: dim),
        ],
      ),
    );
  }

  static String _pays(BuildContext context, PrizeKind kind, double? amount) =>
      switch (kind) {
        .cash when amount != null => promotionAmount(amount),
        _ => context.t.promotions.winners.trophy,
      };
}

class _Cell extends StatelessWidget {
  const _Cell(this._text, {this._style, this._isEnd = false});

  final String _text;
  final TextStyle? _style;

  /// Numbers line up at the end of their column.
  final bool _isEnd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
      child: Text(
        _text,
        textAlign: _isEnd ? .end : .start,
        style: _style ?? AppText.caption,
      ),
    );
  }
}

/// The 20 newest promoted pieces, names masked as the server sends them.
class PromotionWinnersBlock extends StatelessWidget {
  const PromotionWinnersBlock({super.key, required this._winners});

  final List<PromotionWinner> _winners;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions.winners;

    return PfCard(
      key: const ValueKey('promotion-winners'),
      title: t.title,
      child: _winners.isEmpty
          ? EmptyState.line(t.empty)
          : Column(
              crossAxisAlignment: .stretch,
              spacing: 8,
              children: [
                for (final winner in _winners) _WinnerRow(winner: winner),
              ],
            ),
    );
  }
}

/// One winner: the name and the day on the first line, what they won under
/// it — two lines, so a long tier name never pushes a phone row off screen.
class _WinnerRow extends StatelessWidget {
  const _WinnerRow({required this._winner});

  final PromotionWinner _winner;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions.winners;
    final date = DateFormat.MMMd(appDateLocale);

    final prize = switch (_winner) {
      PromotionWinner(:final credits?) => t.credits(n: credits),
      PromotionWinner(:final amountUsd) when amountUsd > 0 => promotionAmount(
        amountUsd,
      ),
      _ => t.trophy,
    };

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 2,
      children: [
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: Text(
                _winner.nickname,
                style: AppText.bodyBold,
                maxLines: 1,
                overflow: .ellipsis,
              ),
            ),
            Text(
              date.format(_winner.wonAt.toLocal()),
              style: AppText.caption.copyWith(color: Palette.inkFaint),
            ),
          ],
        ),
        Text(
          '${tierLabel(context, _winner.tier)} · $prize',
          style: AppText.caption.copyWith(color: Palette.yellow),
        ),
      ],
    );
  }
}

/// The rules in plain words: the description, the period, how a cash prize
/// becomes money, that the server decides every step, and the winners'
/// privacy.
class PromotionRulesBlock extends StatelessWidget {
  const PromotionRulesBlock({super.key, required this._detail});

  final PromotionDetail _detail;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions.rules;
    final dim = AppText.body.copyWith(color: Palette.inkDim, height: 1.5);

    final lines = [
      t.period(range: periodRange(context, _detail.startsAt, _detail.endsAt)),
      if (_detail.wageringMultiplier > 0)
        t.bonus(
          n: _detail.bonusExpiryDays,
          multiplier: _detail.wageringMultiplier,
        )
      else
        t.bonusNoWagering,
      t.server,
      t.privacy,
    ];

    return PfCard(
      key: const ValueKey('promotion-rules'),
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          if (_detail.description.isNotEmpty)
            Text(_detail.description, style: AppText.body),
          for (final line in lines)
            Row(
              crossAxisAlignment: .start,
              spacing: 8,
              children: [
                Text('•', style: dim),
                Expanded(child: Text(line, style: dim)),
              ],
            ),
        ],
      ),
    );
  }
}

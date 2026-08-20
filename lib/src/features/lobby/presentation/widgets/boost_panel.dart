import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/boost_quote.dart';

String _tierName(BuildContext context, BoostTier tier) => switch (tier) {
  .front => context.t.lobby.boost.tierFrontName,
  .spotlight => context.t.lobby.boost.tierSpotName,
  .surface => context.t.lobby.boost.tierSurfaceName,
};

String _tierBenefit(BuildContext context, BoostQuote quote) =>
    switch (quote.tier) {
      .front => context.t.lobby.boost.tierFrontBenefit,
      .spotlight => context.t.lobby.boost.tierSpotBenefit(
        headroom: quote.headroom.toStringAsFixed(0),
      ),
      .surface => context.t.lobby.boost.tierSurfaceBenefit,
    };

/// `.boost-inner` — the inline priority auction that expands under your row.
///
/// Every price in here is derived from the real commissions of the games it
/// would overtake ([boostQuotes]), so "boost to #1" costs what it actually
/// takes to outbid #1. Tiers that cannot be priced honestly — the game is
/// already that high, or the row holding the target place is not on this page —
/// are not offered at all.
class BoostPanel extends HookWidget {
  const BoostPanel({
    super.key,
    required this._quotes,
    required this._position,
    required this._balance,
    required this._onClose,
    required this._onConfirm,
    required this._onAddFunds,
  });

  final List<BoostQuote> _quotes;
  final int _position;
  final double _balance;
  final VoidCallback _onClose;
  final ValueChanged<double> _onConfirm;
  final ValueChanged<double?> _onAddFunds;

  @override
  Widget build(BuildContext context) {
    final offered = _quotes.where((quote) => quote.isAvailable).toList();
    final selected = useState<BoostTier?>(null);

    final quote = offered.isEmpty
        ? null
        : offered.firstWhere(
            (candidate) => candidate.tier == selected.value,
            orElse: () => offered.firstWhere(
              (candidate) => candidate.tier == .front,
              orElse: () => offered.first,
            ),
          );

    final isInsufficient = quote != null && quote.cost > _balance;

    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            crossAxisAlignment: .start,
            children: [
              GlyphBadge(
                icon: Icons.bolt,
                boxSize: 38,
                iconSize: 20,
                background: Palette.yellowFill20,
                radius: const BorderRadius.all(Radius.circular(10)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.t.lobby.boost.heading,
                  style: AppText.display.copyWith(fontSize: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (quote == null)
            Text(context.t.lobby.boost.topAlready, style: AppText.caption)
          else
            for (final offer in offered) ...[
              _TierRow(
                quote: offer,
                isSelected: offer.tier == quote.tier,
                fromPosition: _position,
                onTap: () => selected.value = offer.tier,
              ),
              const SizedBox(height: 9),
            ],
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 10,
            children: [
              GhostButton(
                onPressed: _onClose,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                child: Text(
                  quote == null
                      ? context.t.common.close
                      : context.t.common.cancel,
                ),
              ),
              if (isInsufficient)
                BlueButton(
                  onPressed: () => _onAddFunds(quote.cost - _balance),
                  child: Text(context.t.lobby.balanceCard.addFunds),
                )
              else if (quote != null)
                GoldButton(
                  onPressed: () => _onConfirm(quote.cost),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisSize: .min,
                    children: [
                      Text(
                        '${context.t.lobby.boost.to(pos: quote.targetPosition)} · ',
                      ),
                      Coin(size: 13, color: Palette.onPrimary),
                      Text(' ${quote.cost.toStringAsFixed(0)}'),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A single selectable boost tier in [BoostPanel].
class _TierRow extends StatelessWidget {
  const _TierRow({
    required this._quote,
    required this._isSelected,
    required this._fromPosition,
    required this._onTap,
  });

  final BoostQuote _quote;
  final bool _isSelected;
  final int _fromPosition;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final quote = _quote;
    final isStarred = quote.tier == .spotlight;

    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: _isSelected ? Palette.yellowFill08 : Palette.navy2,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: _isSelected ? Palette.yellow : Palette.line,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .start,
                children: [
                  Text(
                    '${isStarred ? '★' : ''}#${quote.targetPosition}',
                    style: AppText.display.copyWith(
                      fontSize: 26,
                      height: 1,
                      color: Palette.yellow,
                    ),
                  ),
                  Text(
                    context.t.lobby.boost.fromPosition(pos: _fromPosition),
                    style: AppText.badge.copyWith(color: Palette.inkFaint),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          _tierName(context, quote.tier),
                          style: AppText.bodyStrong,
                        ),
                      ),
                      if (quote.tier == .front) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: const BoxDecoration(
                            color: Palette.yellow,
                            borderRadius: BorderRadius.all(Radius.circular(6)),
                          ),
                          child: Text(
                            context.t.lobby.boost.recommended,
                            style: AppText.badge.copyWith(
                              color: Palette.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _tierBenefit(context, quote),
                    style: AppText.caption.copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: .min,
              crossAxisAlignment: .end,
              children: [
                CoinAmount(
                  amount: quote.cost.toStringAsFixed(0),
                  size: 14,
                  style: AppText.bodyStrong.copyWith(fontSize: 19),
                ),
                Text(
                  context.t.lobby.boost.oneOff.toUpperCase(),
                  style: AppText.badge.copyWith(
                    letterSpacing: .3,
                    color: Palette.inkFaint,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

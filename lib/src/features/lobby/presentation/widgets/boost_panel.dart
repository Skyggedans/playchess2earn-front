import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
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
///
/// A balance still on its way is not a zero (EG-772): judged as one, every
/// tier read "Not enough funds" until the wallet answered. While it loads the
/// boost waits on a small spinner and nothing is judged; a read that failed
/// says so with Try again.
class BoostPanel extends HookWidget {
  const BoostPanel({
    super.key,
    required this._quotes,
    required this._position,
    required this._total,
    required this._sortLabel,
    required this._balance,
    required this._onClose,
    required this._onConfirm,
    required this._onAddFunds,
    this._onRetryBalance,
  });

  final List<BoostQuote> _quotes;
  final int _position;

  /// How many games are waiting — the denominator the explainer needs to make
  /// "#9" mean something.
  final int _total;

  /// The ordering actually in effect, named rather than assumed: the mockup's
  /// copy says "sorted by newest first", which is not how this lobby ranks.
  final String _sortLabel;

  /// Null until the wallet has answered.
  final double? _balance;
  final VoidCallback _onClose;
  final ValueChanged<double> _onConfirm;
  final ValueChanged<double?> _onAddFunds;

  /// Reads the balance again. Non-null only when the last read failed, which
  /// is how a null [_balance] tells a failure from a balance still loading.
  final VoidCallback? _onRetryBalance;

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

    final balance = _balance;
    final onRetryBalance = _onRetryBalance;
    final isBalancePending = balance == null && onRetryBalance == null;

    // What the chosen tier needs beyond the balance; null when it is covered,
    // and while the balance is not known.
    final shortfall = switch ((quote, balance)) {
      (final quote?, final balance?) when quote.cost > balance =>
        quote.cost - balance,
      _ => null,
    };
    final l10n = context.t.lobby.boost;

    // `.boost-opt` tightens twice on the way down (`design/homepage.css:687`
    // and `:736-739`): the radio goes, the rank column steps 64 → 52 → 46, and
    // the padding closes up. Viewport rules, so they read the window.
    final window = MediaQuery.sizeOf(context).width;
    final isTightPanel = window <= Breakpoints.tablet;
    final rankWidth = window <= Breakpoints.tinyPhone
        ? 46.0
        : isTightPanel
        ? 52.0
        : 64.0;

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
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Text(
                      l10n.heading,
                      style: AppText.display.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    // Why the panel exists, in the terms this lobby actually
                    // works in — boost first, then the chosen key.
                    Text(
                      l10n.sub(
                        sort: _sortLabel.toLowerCase(),
                        pos: _position,
                        total: _total,
                      ),
                      style: AppText.caption.copyWith(height: 1.45),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (quote == null)
            // Which of the three reasons, not one sentence for all of them: a
            // game at #20 was being told it was already at the top, directly
            // under the line saying it sits at #20.
            Text(
              _quotes.any((offer) => offer.unavailable == .noRowHoldsThatPlace)
                  ? l10n.cannotPrice
                  : l10n.topAlready,
              style: AppText.caption,
            )
          else
            // `.boost-options` is a column (`design/homepage.css:378`), and
            // its gap closes to 8 on a small phone (`:735`). An earlier pass
            // made this a three-across grid on the strength of `.boost-tiers`
            // (`:366`) — which turns out to be dead CSS: no element in any
            // `design/*.jsx` carries that class, and `design/home-lobby.jsx:129`
            // renders `.boost-options`. Three across was also unreachable, the
            // panel never being wider than 886.
            for (final (index, offer) in offered.indexed) ...[
              if (index > 0) SizedBox(height: isTightPanel ? 8 : 9),
              _TierRow(
                quote: offer,
                isSelected: offer.tier == quote.tier,
                fromPosition: _position,
                isTight: isTightPanel,
                isStacked: window <= Breakpoints.tinyPhone,
                rankWidth: rankWidth,
                onTap: () => selected.value = offer.tier,
              ),
            ],
          const SizedBox(height: 14),
          if (quote != null) ...[
            const _BoostNote(),
            const SizedBox(height: 12),
            if (balance == null && onRetryBalance != null)
              _BalanceFailed(onRetry: onRetryBalance)
            else if (shortfall != null)
              _Insufficient(
                shortfall: shortfall,
                targetPosition: quote.targetPosition,
              )
            else
              _PayLine(cost: quote.cost, balance: balance),
            const SizedBox(height: 12),
          ] else
            const SizedBox(height: 4),
          Builder(
            builder: (context) {
              // `.boost-foot .btn { flex: 1 1 100% }` at ≤460 — two buttons
              // side by side on a small phone leaves neither of them tappable.
              //
              // A viewport query, so it reads the window: the panel's own width
              // is the lobby column minus its padding, which put the stack at a
              // window of ~552 instead of 460.
              final isStacked =
                  MediaQuery.sizeOf(context).width <= Breakpoints.tinyPhone;

              final cancel = GhostButton(
                onPressed: _onClose,
                expand: isStacked,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                child: Text(
                  quote == null
                      ? context.t.common.close
                      : context.t.common.cancel,
                ),
              );

              final action = shortfall != null
                  ? BlueButton(
                      onPressed: () => _onAddFunds(shortfall),
                      expand: isStacked,
                      child: Text(context.t.lobby.balanceCard.addFunds),
                    )
                  : quote == null
                  ? null
                  : GoldButton(
                      onPressed: balance == null
                          ? null
                          : () => _onConfirm(quote.cost),
                      expand: isStacked,
                      isBusy: isBalancePending,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: .min,
                        mainAxisAlignment: .center,
                        children: [
                          // The price is the part that must survive; the label
                          // yields, because on a phone the button is as wide as
                          // the panel and no wider.
                          Flexible(
                            child: Text(
                              '${l10n.to(pos: quote.targetPosition)} · ',
                              overflow: .ellipsis,
                            ),
                          ),
                          Coin(size: 13, color: Palette.onPrimary),
                          Text(' ${quote.cost.toStringAsFixed(0)}'),
                        ],
                      ),
                    );

              if (isStacked) {
                return Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    if (action != null) ...[action, const SizedBox(height: 10)],
                    cancel,
                  ],
                );
              }

              return Wrap(
                alignment: .end,
                spacing: 10,
                runSpacing: 10,
                children: [cancel, ?action],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// `.bo-radio` — the dot that says which tier is selected.
class _TierRadio extends StatelessWidget {
  const _TierRadio({required this._isSelected});

  final bool _isSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: .circle,
        border: Border.all(
          color: _isSelected ? Palette.yellow : Palette.lineStrong,
          width: 2,
        ),
      ),
      child: _isSelected
          ? const Center(
              child: SizedBox(
                width: 8,
                height: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Palette.yellow,
                    shape: .circle,
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

/// `.boost-note` — that the auction is an auction.
///
/// Kept because it is true of how the ranking works, unlike the mockup's
/// "matches ~5× faster", which the platform does not measure and so cannot say.
class _BoostNote extends StatelessWidget {
  const _BoostNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: .start,
      children: [
        const Icon(Icons.shield_outlined, size: 14, color: Palette.inkFaint),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            context.t.lobby.boost.note,
            style: AppText.captionFaint.copyWith(height: 1.45),
          ),
        ),
      ],
    );
  }
}

/// `.bf-bal` — what leaves the balance and what is left of it.
///
/// The panel priced the boost and then said nothing about the account it comes
/// out of, which is the one number somebody about to spend wants.
class _PayLine extends StatelessWidget {
  const _PayLine({required this._cost, required this._balance});

  final double _cost;

  /// Null while the wallet has not answered: what is left of it is not said
  /// until it is known.
  final double? _balance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.lobby.boost;

    return Wrap(
      crossAxisAlignment: .center,
      spacing: 6,
      children: [
        Text(l10n.payLine, style: AppText.caption),
        _Amount(amount: _cost),
        if (_balance case final balance?) ...[
          Text('·', style: AppText.captionFaint),
          Text(l10n.balanceAfter, style: AppText.caption),
          _Amount(amount: (balance - _cost).clamp(0, double.infinity)),
        ],
      ],
    );
  }
}

/// The balance could not be read, with the one way forward beside it.
class _BalanceFailed extends StatelessWidget {
  const _BalanceFailed({required this._onRetry});

  final VoidCallback _onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            context.t.lobby.boost.balanceFailed,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ),
        const SizedBox(width: 10),
        GhostButton(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          onPressed: _onRetry,
          child: Text(context.t.lobby.board.retry),
        ),
      ],
    );
  }
}

/// `.boost-err` — the shortfall, said in words rather than implied by a button.
class _Insufficient extends StatelessWidget {
  const _Insufficient({
    required this._shortfall,
    required this._targetPosition,
  });

  final double _shortfall;
  final int _targetPosition;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.lobby.boost;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.redFill12,
        borderRadius: AppRadii.brSm,
      ),
      child: Wrap(
        crossAxisAlignment: .center,
        spacing: 6,
        children: [
          const Icon(Icons.bolt, size: 14, color: Palette.red),
          Text(
            l10n.insufficient,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
          _Amount(amount: _shortfall, color: Palette.red),
          Text(
            l10n.insufficientSuffix(pos: _targetPosition),
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ],
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({required this._amount, this._color});

  final double _amount;
  final Color? _color;

  @override
  Widget build(BuildContext context) {
    return CoinAmount(
      amount: formatCoinAmount(_amount),
      size: 12,
      style: AppText.captionStrong.copyWith(color: _color),
    );
  }
}

/// A single selectable boost tier in [BoostPanel].
class _TierRow extends StatelessWidget {
  const _TierRow({
    required this._quote,
    required this._isSelected,
    required this._fromPosition,
    required this._isTight,
    required this._isStacked,
    required this._rankWidth,
    required this._onTap,
  });

  final BoostQuote _quote;
  final bool _isSelected;
  final int _fromPosition;

  /// The panel's two compaction steps, decided once above rather than measured
  /// here: every tier is the panel's width, so they cannot differ.
  final bool _isTight;

  /// The ≤460 regrid (`design/homepage.css:739`): the rank keeps its column
  /// and everything right of it stacks into 'name price' over 'benefit', so
  /// the sentence explaining the tier gets the whole width rather than the
  /// third of it left between the name and the price.
  final bool _isStacked;
  final double _rankWidth;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final quote = _quote;
    final isStarred = quote.tier == .spotlight;

    final name = Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: .center,
      children: [
        Text(_tierName(context, quote.tier), style: AppText.bodyStrong),
        if (quote.tier == .front)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: const BoxDecoration(
              color: Palette.yellow,
              borderRadius: BorderRadius.all(Radius.circular(6)),
            ),
            child: Text(
              context.t.lobby.boost.recommended,
              style: AppText.badge.copyWith(color: Palette.onPrimary),
            ),
          ),
      ],
    );

    final benefit = Text(
      _tierBenefit(context, quote),
      style: AppText.caption.copyWith(height: 1.4),
    );

    final price = Column(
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
    );

    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: _isTight ? 12 : 15,
          vertical: _isTight ? 11 : 13,
        ),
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
            // `.bo-radio` — the mockup states the choice with a dot as well as
            // the frame, and a border colour alone is a weak thing to hang a
            // paid decision on. It is also the first thing the CSS deletes when
            // the row gets tight (`design/homepage.css:688,737`), and those 29
            // pixels are not spare: with the dot kept, the row overflowed a
            // phone by 45.
            if (!_isTight) ...[
              _TierRadio(isSelected: _isSelected),
              const SizedBox(width: 11),
            ],
            SizedBox(
              width: _rankWidth,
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
            SizedBox(width: _isTight ? 10 : 14),
            // The badge in [name] drops to its own line rather than pushing
            // the name off the tier: it is fixed width, so in a three-across
            // grid there is not always room for both. The name is bounded by
            // the tier so a long one wraps instead of overflowing — `Wrap`
            // hands its children no width of their own.
            if (_isStacked)
              Expanded(
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .stretch,
                  children: [
                    Row(
                      crossAxisAlignment: .end,
                      children: [
                        Expanded(child: name),
                        const SizedBox(width: 10),
                        price,
                      ],
                    ),
                    const SizedBox(height: 4),
                    benefit,
                  ],
                ),
              )
            else ...[
              Expanded(
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .start,
                  children: [name, const SizedBox(height: 3), benefit],
                ),
              ),
              const SizedBox(width: 10),
              price,
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

typedef _Tier = ({
  String key,
  int cost,
  int targetIdx,
  int pos,
  String speed,
  bool rec,
  bool star,
});

String _tierName(BuildContext context, String key) => switch (key) {
  'front' => context.t.lobby.boost.tierFrontName,
  'spot' => context.t.lobby.boost.tierSpotName,
  _ => context.t.lobby.boost.tierSurfaceName,
};

String _tierBenefit(BuildContext context, String key) => switch (key) {
  'front' => context.t.lobby.boost.tierFrontBenefit,
  'spot' => context.t.lobby.boost.tierSpotBenefit,
  _ => context.t.lobby.boost.tierSurfaceBenefit,
};

/// `.boost-inner` — the inline boost auction that expands under your row.
class BoostPanel extends StatefulWidget {
  const BoostPanel({
    super.key,
    required this.rank,
    required this.balance,
    required this.onClose,
    required this.onConfirm,
  });

  final int rank;
  final double balance;
  final VoidCallback onClose;
  final ValueChanged<int> onConfirm;

  @override
  State<BoostPanel> createState() => _BoostPanelState();
}

class _BoostPanelState extends State<BoostPanel> {
  static const _tiers = <_Tier>[
    (
      key: 'surface',
      cost: 5,
      targetIdx: 2,
      pos: 3,
      speed: '~2× faster',
      rec: false,
      star: false,
    ),
    (
      key: 'front',
      cost: 10,
      targetIdx: 0,
      pos: 1,
      speed: '~5× faster',
      rec: true,
      star: false,
    ),
    (
      key: 'spot',
      cost: 20,
      targetIdx: 0,
      pos: 1,
      speed: '~5× faster + holds',
      rec: false,
      star: true,
    ),
  ];

  String _sel = 'front';

  @override
  Widget build(BuildContext context) {
    final tier = _tiers.firstWhere((t) => t.key == _sel);
    final insufficient = tier.cost > widget.balance;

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
          for (final t in _tiers) ...[
            _TierRow(
              tier: t,
              selected: _sel == t.key,
              fromRank: widget.rank,
              onTap: () => setState(() => _sel = t.key),
            ),
            const SizedBox(height: 9),
          ],
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 10,
            children: insufficient
                ? [
                    BlueButton(
                      onPressed: () {},
                      child: Text(context.t.lobby.balanceCard.addFunds),
                    ),
                  ]
                : [
                    GhostButton(
                      onPressed: widget.onClose,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      child: Text(context.t.common.cancel),
                    ),
                    GoldButton(
                      onPressed: () => widget.onConfirm(tier.targetIdx),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: .min,
                        children: [
                          Text('${context.t.lobby.boost.to(pos: tier.pos)} · '),
                          Coin(size: 13, color: Palette.onPrimary),
                          Text(' ${tier.cost}'),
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
    required this.tier,
    required this.selected,
    required this.fromRank,
    required this.onTap,
  });

  final _Tier tier;
  final bool selected;
  final int fromRank;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = tier;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? Palette.yellowFill08 : Palette.navy2,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: selected ? Palette.yellow : Palette.line,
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
                    '${t.star ? '★' : ''}#${t.pos}',
                    style: AppText.display.copyWith(
                      fontSize: 26,
                      height: 1,
                      color: Palette.yellow,
                    ),
                  ),
                  Text(
                    'from #$fromRank',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Palette.inkFaint,
                    ),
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
                          _tierName(context, t.key),
                          style: AppText.bodyStrong,
                        ),
                      ),
                      if (t.rec) ...[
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
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Palette.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _tierBenefit(context, t.key),
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: Palette.inkDim,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: .min,
                    children: [
                      Icon(Icons.schedule, size: 11, color: Palette.green),
                      const SizedBox(width: 5),
                      Text(
                        context.t.lobby.boost.matches(speed: t.speed),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Palette.green,
                        ),
                      ),
                    ],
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
                  amount: '${t.cost}',
                  size: 14,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  context.t.lobby.boost.oneOff.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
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

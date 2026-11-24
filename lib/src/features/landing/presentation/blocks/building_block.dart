import 'package:flutter/material.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "Building in public" (EG-816): what works on the site today and what comes
/// next, in plain words — features a visitor can try, never internal figures.
class BuildingBlock extends StatelessWidget {
  const BuildingBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.building;

    final columns = <Widget>[
      _StatusList(
        title: t.todayTitle,
        items: t.today,
        icon: Icons.check_circle_outline,
        iconColor: Palette.green,
      ),
      _StatusList(
        title: t.nextTitle,
        items: t.next,
        icon: Icons.schedule_rounded,
        iconColor: Palette.inkFaint,
      ),
    ];

    return LandingSection(
      deep: true,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          SectionHead(
            eyebrow: t.eyebrow,
            title: [
              TextSpan(text: t.titleLead),
              goldSpan(t.titleAccent),
            ],
            lede: t.lede,
          ),
          const SizedBox(height: 40),
          AdaptiveColumns(minItemWidth: 300, maxColumns: 2, children: columns),
        ],
      ),
    );
  }
}

class _StatusList extends StatelessWidget {
  const _StatusList({
    required this._title,
    required this._items,
    required this._icon,
    required this._iconColor,
  });

  final String _title;
  final List<String> _items;
  final IconData _icon;
  final Color _iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(
            _title.toUpperCase(),
            style: AppText.label.copyWith(color: Palette.yellow),
          ),
          const SizedBox(height: 16),
          for (final item in _items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: .start,
                spacing: 12,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(_icon, size: 18, color: _iconColor),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: AppText.body.copyWith(height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

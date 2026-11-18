import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/content/presentation/widgets/content_column.dart';
import 'package:playchess2earn/src/features/content/presentation/widgets/variant_card.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/shared/domain/time_control_presets.dart';

/// The order the guide lists the variants in — the create-game picker's, so a
/// reader meets them in the order they will choose from.
const _guideOrder = <GameVariant>[
  .classic,
  .crazyHouse,
  .chess960,
  .kingOfTheHill,
  .threeCheck,
  .atomic,
  .antiChess,
  .horde,
  .racingKings,
];

/// The variants guide (`/variants`): every variant the app plays, each with its
/// starting position drawn on the app's own board, what changes in its rules
/// and how it is won — after one card of the time controls they all share.
///
/// The time controls are a single card rather than a line on each variant
/// because they are the same for all nine: repeating one list nine times would
/// read as nine different ones.
class VariantsGuidePage extends StatelessWidget {
  const VariantsGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.content.variants;

    return ContentColumn(
      children: [
        ContentMasthead(
          icon: Icons.extension_outlined,
          title: t.title,
          lede: t.lede,
        ),
        const SizedBox(height: 24),
        const _TimeControlsCard(),
        for (final variant in _guideOrder) ...[
          const SizedBox(height: 14),
          VariantCard(variant: variant),
        ],
      ],
    );
  }
}

/// The presets the create-game form offers, grouped by speed.
class _TimeControlsCard extends StatelessWidget {
  const _TimeControlsCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.content.variants.timeControls;

    return PfCard(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          ContentParagraph(t.note),
          for (final speed in GameSpeedClass.values) ...[
            const SizedBox(height: 12),
            _SpeedRow(speed: speed),
          ],
        ],
      ),
    );
  }
}

class _SpeedRow extends StatelessWidget {
  const _SpeedRow({required this._speed});

  final GameSpeedClass _speed;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: .center,
      children: [
        SizedBox(
          width: 86,
          child: Text(_speed.label(context), style: AppText.captionStrong),
        ),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (minutes, increment) in popularTimeControlsOf(_speed))
                _PresetChip(label: '$minutes+$increment'),
            ],
          ),
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.line),
      ),
      child: Text(
        _label,
        style: AppText.captionStrong.copyWith(color: Palette.yellow),
      ),
    );
  }
}

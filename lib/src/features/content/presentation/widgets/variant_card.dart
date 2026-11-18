import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/content/domain/variant_start_positions.dart';
import 'package:playchess2earn/src/features/content/presentation/widgets/content_column.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

/// One variant on the guide: its starting position beside its rules and how it
/// is won. The diagram sits above the copy on a phone, where a board beside a
/// paragraph would squeeze both.
class VariantCard extends StatelessWidget {
  const VariantCard({super.key, required this._variant});

  /// The diagram's side. Small on purpose — it shows the array, not a game.
  static const double diagramSize = 132;

  final GameVariant _variant;

  @override
  Widget build(BuildContext context) {
    final diagram = _Diagram(variant: _variant);
    final copy = _Copy(variant: _variant);

    return PfCard(
      titleWidget: Row(
        children: [
          GameVariantIcon(variant: _variant, color: _variant.color, size: 18),
          const SizedBox(width: 8),
          Flexible(child: Text(_variant.label(context), style: AppText.h3)),
        ],
      ),
      child: AdaptiveArea(
        at: Breakpoints.smallPhone,
        narrow: (_) => Column(
          crossAxisAlignment: .stretch,
          children: [
            Center(child: diagram),
            const SizedBox(height: 14),
            copy,
          ],
        ),
        wide: (_) => Row(
          crossAxisAlignment: .start,
          children: [
            diagram,
            const SizedBox(width: 18),
            Expanded(child: copy),
          ],
        ),
      ),
    );
  }
}

/// The starting position on the viewer's own board and piece set, with a
/// caption that says what it is.
class _Diagram extends ConsumerWidget {
  const _Diagram({required this._variant});

  final GameVariant _variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.content.variants;
    final appearance = ref.watch(boardAppearanceProvider);

    return SizedBox(
      width: VariantCard.diagramSize,
      child: Column(
        mainAxisSize: .min,
        children: [
          ClipRRect(
            borderRadius: AppRadii.brSm,
            child: cg.StaticChessboard(
              size: VariantCard.diagramSize,
              orientation: .white,
              fen: variantStartFen(_variant),
              settings: cg.StaticChessboardSettings(
                colorScheme: appearance.colorScheme,
                pieceAssets: appearance.pieceAssets,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _variant == .chess960 ? t.diagramCaption960 : t.diagramCaption,
            textAlign: .center,
            style: AppText.captionFaint,
          ),
        ],
      ),
    );
  }
}

class _Copy extends StatelessWidget {
  const _Copy({required this._variant});

  final GameVariant _variant;

  @override
  Widget build(BuildContext context) {
    final t = context.t.content.variants;

    final (rules, win) = switch (_variant) {
      .classic => (t.classic.rules, t.classic.win),
      .crazyHouse => (t.crazyHouse.rules, t.crazyHouse.win),
      .chess960 => (t.chess960.rules, t.chess960.win),
      .kingOfTheHill => (t.kingOfTheHill.rules, t.kingOfTheHill.win),
      .threeCheck => (t.threeCheck.rules, t.threeCheck.win),
      .atomic => (t.atomic.rules, t.atomic.win),
      .antiChess => (t.antiChess.rules, t.antiChess.win),
      .horde => (t.horde.rules, t.horde.win),
      .racingKings => (t.racingKings.rules, t.racingKings.win),
    };

    final speeds = GameSpeedClass.values
        .map((speed) => speed.label(context))
        .join(' · ');

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(
          _variant.description(context),
          style: AppText.bodyStrong.copyWith(color: _variant.color),
        ),
        const SizedBox(height: 12),
        Text(t.rulesLabel.toUpperCase(), style: AppText.label),
        const SizedBox(height: 4),
        ContentParagraph(rules),
        const SizedBox(height: 12),
        Text(t.winLabel.toUpperCase(), style: AppText.label),
        const SizedBox(height: 4),
        ContentParagraph(win),
        const SizedBox(height: 12),
        Text(
          '${t.timeControls.playedAt}: $speeds',
          style: AppText.captionFaint,
        ),
      ],
    );
  }
}

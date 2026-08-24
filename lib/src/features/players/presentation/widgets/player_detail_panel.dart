import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_preview.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_cells.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// The selected player, laid out as a column beside the table (wide) or inside
/// a bottom sheet (narrow).
///
/// Unlike the hover card this one keeps its actions: it stays until it is
/// dismissed, so Follow and Challenge are reachable rather than something to
/// chase. Closing is a cross of its own — the panel is not a page, so browser
/// Back has nothing to do with it.
class PlayerDetailPanel extends ConsumerWidget {
  const PlayerDetailPanel({super.key, required this.player, this.onClose});

  final Player player;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.players.preview;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        if (onClose != null)
          Align(
            alignment: .topRight,
            child: IconButton(
              onPressed: onClose,
              tooltip: t.close,
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close_rounded, color: Palette.inkDim),
            ),
          ),
        PlayerPreview(player: player),
        const SizedBox(height: 16),
        // The same actions the row carries — one source of truth for who may
        // challenge whom, and for what the heart does.
        PlayerActions(player: player),
        const SizedBox(height: 12),
        Center(
          child: ProfileLink(
            nickname: player.nickname,
            child: Text(
              t.viewProfile,
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
        ),
      ],
    );
  }
}

/// The panel in its own card, for the column beside the table.
///
/// Mounted only while a row is selected — the host drops the whole column
/// otherwise, because an empty "pick somebody" box would cost the identity
/// column 260px for the whole time nobody has picked anyone.
class PlayerDetailRail extends ConsumerWidget {
  const PlayerDetailRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedPlayerProvider);
    final t = context.t.players.preview;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: selected == null
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                t.selectHint,
                style: AppText.caption.copyWith(color: Palette.inkDim),
              ),
            )
          : PlayerDetailPanel(
              player: selected,
              onClose: ref.read(selectedPlayerProvider.notifier).clear,
            ),
    );
  }
}

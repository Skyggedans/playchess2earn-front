import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart' show useHasHover;
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_players.dart';

/// A games-table row that peeks at how its board ended (EG-814): a mini board
/// of the final position, the last move marked, and how it was decided.
///
/// On a host that hovers it opens while the pointer is over the row; on touch,
/// a long press opens it until the finger lifts — a tap still goes through to
/// the row and opens the game. A row with no final position on record (one
/// from before the server kept it) has nothing to show and peeks at nothing.
///
/// The preview draws over the table and lets every pointer through, so moving
/// down the list moves the preview with it instead of covering the next row.
class GamePreview extends HookWidget {
  const GamePreview({super.key, required this.game, required this.child});

  /// Room the preview needs above the row before it opens below it instead.
  static const double _room = 250;

  final RecentGame game;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Unconditionally, before any early return: a hover-only reveal must be
    // gated on the host actually hovering, or touch never reaches it.
    final hasHover = useHasHover();
    final controller = useOverlayPortalController();
    final link = useMemoized(LayerLink.new);
    final isAbove = useState(true);

    if (game.finalFen == null) return child;

    void show() {
      final box = context.findRenderObject();

      if (box is RenderBox && box.hasSize) {
        isAbove.value = box.localToGlobal(Offset.zero).dy > _room;
      }

      controller.show();
    }

    final direction = Directionality.of(context);
    final start = direction == .rtl ? -1.0 : 1.0;

    return CompositedTransformTarget(
      link: link,
      child: OverlayPortal(
        controller: controller,
        overlayChildBuilder: (_) => Align(
          alignment: .topLeft,
          child: CompositedTransformFollower(
            link: link,
            showWhenUnlinked: false,
            targetAnchor:
                (isAbove.value
                        ? AlignmentDirectional.topStart
                        : AlignmentDirectional.bottomStart)
                    .resolve(direction),
            followerAnchor:
                (isAbove.value
                        ? AlignmentDirectional.bottomStart
                        : AlignmentDirectional.topStart)
                    .resolve(direction),
            offset: Offset(72 * start, isAbove.value ? -4 : 4),
            child: IgnorePointer(child: GamePreviewCard(game: game)),
          ),
        ),
        child: MouseRegion(
          onEnter: hasHover ? (_) => show() : null,
          onExit: hasHover ? (_) => controller.hide() : null,
          child: GestureDetector(
            onLongPressStart: (_) => show(),
            onLongPressEnd: (_) => controller.hide(),
            onLongPressCancel: controller.hide,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The preview itself: the final position from the profile owner's seat, the
/// move into it highlighted, and the ending under it (`Checkmate · 34 moves`).
class GamePreviewCard extends ConsumerWidget {
  const GamePreviewCard({super.key, required this.game});

  static const double boardSize = 168;

  final RecentGame game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(boardAppearanceProvider);

    final lastMove = switch (game.lastMove) {
      final uci? => dc.Move.parse(uci),
      null => null,
    };

    final ending = switch (game.conclusion) {
      final reason? => gameEndingLabel(context, reason),
      null => null,
    };

    final moves = game.moveCount > 0
        ? context.t.user.profile.games.moves(n: game.moveCount)
        : null;

    final caption = [?ending, ?moves].join(' · ');

    return Material(
      type: .transparency,
      child: Container(
        // The padding and the hairline border either side of the board.
        width: boardSize + 22,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: Palette.lineStrong),
          boxShadow: const [
            BoxShadow(
              color: Color(0x99000000),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            ClipRRect(
              borderRadius: AppRadii.brSm,
              child: cg.StaticChessboard(
                size: boardSize,
                orientation: game.isWhite ? dc.Side.white : dc.Side.black,
                fen: game.finalFen!,
                lastMove: lastMove,
                settings: cg.StaticChessboardSettings(
                  colorScheme: appearance.colorScheme,
                  pieceAssets: appearance.pieceAssets,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                GameResultBadge(result: game.result),
                if (caption.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      caption,
                      maxLines: 2,
                      overflow: .ellipsis,
                      style: AppText.caption.copyWith(fontSize: 12),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

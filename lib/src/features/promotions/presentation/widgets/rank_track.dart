import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';
import 'package:playchess2earn/src/features/promotions/presentation/promotion_format.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';

/// What the pawn on the track is doing, for the board to draw.
enum PawnPose {
  /// No pawn placed yet: a faint one waits on rank 2.
  waiting,

  /// On the board, at its rank.
  standing,

  /// Taken: knocked off the track at its rank.
  captured,

  /// Reached rank 8 and became a piece.
  promoted,
}

/// The Pawn Promotion board (EG-815): one file of a chessboard, ranks 8 to 2
/// top to bottom, in the player's own board colours and piece set, with the
/// pawn on its rank.
///
/// Every move is animated — the pawn climbs, a captured pawn is knocked off,
/// a promoted one turns into its piece — unless the system asks for reduced
/// motion, when each state is simply drawn.
class RankTrack extends ConsumerWidget {
  const RankTrack({
    super.key,
    required this._rank,
    required this._pose,
    this._promotedTier,
    this._squareSize = 48,
  });

  final int _rank;
  final PawnPose _pose;
  final PrizeTier? _promotedTier;
  final double _squareSize;

  static const _ranks = [8, 7, 6, 5, 4, 3, 2];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(boardAppearanceProvider);
    final isStill = MediaQuery.disableAnimationsOf(context);
    final duration = isStill
        ? Duration.zero
        : const Duration(milliseconds: 420);
    final t = context.t.promotions.play;

    final top = (8 - _rank.clamp(2, 8)) * _squareSize;
    final pieceKind = _pose == .promoted
        ? pieceKindOf(_promotedTier ?? .queen)
        : dc.PieceKind.whitePawn;

    final piece = Image(
      key: ValueKey('promotion-piece-${_pose.name}-${_promotedTier?.name}'),
      image: appearance.pieceAssets[pieceKind ?? dc.PieceKind.whitePawn]!,
      width: _squareSize * 0.86,
      height: _squareSize * 0.86,
    );

    return Row(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        Column(
          children: [
            for (final rank in _ranks)
              SizedBox(
                height: _squareSize,
                child: Center(
                  child: Text(
                    '$rank',
                    style: AppText.caption.copyWith(
                      color: rank == _rank && _pose != .waiting
                          ? Palette.yellow
                          : Palette.inkFaint,
                    ),
                  ),
                ),
              ),
          ],
        ),
        Semantics(
          label: t.rank(n: _rank),
          child: ClipRRect(
            borderRadius: AppRadii.brMd,
            child: SizedBox(
              width: _squareSize,
              height: _squareSize * _ranks.length,
              child: Stack(
                clipBehavior: .none,
                children: [
                  Column(
                    children: [
                      for (final rank in _ranks)
                        Container(
                          width: _squareSize,
                          height: _squareSize,
                          // a-file colouring: a1 is dark, so odd ranks are.
                          color: rank.isOdd
                              ? appearance.colorScheme.darkSquare
                              : appearance.colorScheme.lightSquare,
                          child: rank == 8
                              ? const Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Color(0x33000000),
                                )
                              : null,
                        ),
                    ],
                  ),
                  AnimatedPositioned(
                    key: E2eKeys.promotionPawn,
                    duration: duration,
                    curve: Curves.easeOutBack,
                    top: top,
                    left: 0,
                    right: 0,
                    height: _squareSize,
                    child: AnimatedSlide(
                      duration: duration,
                      curve: Curves.easeIn,
                      offset: _pose == .captured
                          ? const Offset(1.4, 0.2)
                          : Offset.zero,
                      child: AnimatedOpacity(
                        duration: duration,
                        opacity: switch (_pose) {
                          .waiting => 0.35,
                          .captured => 0,
                          _ => 1,
                        },
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: isStill
                                ? Duration.zero
                                : const Duration(milliseconds: 650),
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(
                                  scale: CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.elasticOut,
                                  ),
                                  child: child,
                                ),
                            child: piece,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

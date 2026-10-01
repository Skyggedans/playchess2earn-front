import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/maintenance/domain/entities/maintenance_status.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';

/// The viewer's own game as it stood when the lights went out (design
/// `.maint-mygame`): the position, the stopped clocks and the stake in escrow.
///
/// The board is deliberately concrete. "Your game is safe" is a claim; the
/// actual position with the actual clocks frozen on it is evidence, and this is
/// the one screen where the difference matters most.
class PausedGameCard extends ConsumerWidget {
  const PausedGameCard({super.key, required this.game});

  /// Matches the mockup's 72px thumbnail.
  static const double _boardSize = 72;

  final MaintenancePausedGame game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.maintenance.yourGame;
    final opponent = game.opponentNickname;
    final stake = game.stakeUsd;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        crossAxisAlignment: .center,
        children: [
          SizedBox(
            width: _boardSize,
            child: BoardWithHands(
              fen: game.fen,
              bottom: game.viewerSide ?? .white,
              board: _Board(
                fen: game.fen,
                viewerSide: game.viewerSide,
                size: _boardSize,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: opponent == null
                            ? t.versusUnknown
                            : t.versus(opponent: opponent),
                        style: AppText.bodyBold.copyWith(
                          fontSize: 12.5,
                          height: 1.5,
                        ),
                      ),
                      if (game.moveNumber != null)
                        TextSpan(text: t.pausedAtMove(move: game.moveNumber!)),
                    ],
                  ),
                  style: AppText.bodyDim.copyWith(fontSize: 12.5, height: 1.5),
                ),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        t.clocks(
                          white: _clock(game.whiteClockSeconds),
                          black: _clock(game.blackClockSeconds),
                        ),
                        style: AppText.captionFaint.copyWith(height: 1.5),
                      ),
                    ),
                    if (stake != null && stake > 0) ...[
                      Text(
                        t.separator,
                        style: AppText.captionFaint.copyWith(height: 1.5),
                      ),
                      CoinAmount(
                        amount: _stake(stake),
                        size: 12,
                        style: AppText.captionFaint.copyWith(
                          height: 1.5,
                          color: Palette.yellow,
                        ),
                      ),
                      Text(
                        ' ${t.stake}',
                        style: AppText.captionFaint.copyWith(height: 1.5),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// `mm:ss`, and `h:mm:ss` for the long time controls. An em dash when the
  /// server sent no clock — a zero there would read as "you have flagged", which
  /// is the one thing this screen exists to promise did not happen.
  static String _clock(int? seconds) {
    if (seconds == null) return '\u2014';

    final safe = seconds < 0 ? 0 : seconds;
    final hours = safe ~/ 3600;
    final minutes = (safe % 3600) ~/ 60;

    final ss = (safe % 60).toString().padLeft(2, '0');

    if (hours == 0) return '$minutes:$ss';

    return '$hours:${minutes.toString().padLeft(2, '0')}:$ss';
  }

  /// Whole dollars stay whole; anything else keeps its cents.
  static String _stake(double amount) =>
      amount == amount.roundToDouble() && amount.abs() < 1000000
      ? amount.toStringAsFixed(0)
      : amount.toStringAsFixed(2);
}

/// The frozen position, drawn with the viewer's own board and piece set.
///
/// Falls back to an empty plaque rather than throwing when the fen is missing or
/// unparseable: the card's job is reassurance, and a crash here would take the
/// whole wall down with it.
class _Board extends ConsumerWidget {
  const _Board({
    required this.fen,
    required this.viewerSide,
    required this.size,
  });

  final String? fen;
  final GameSide? viewerSide;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(boardAppearanceProvider);
    final position = fen;

    return Container(
      width: size,
      height: size,
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brSm,
      ),
      child: position == null
          ? null
          : cg.StaticChessboard(
              size: size,
              orientation: viewerSide == .black ? dc.Side.black : dc.Side.white,
              fen: position,
              settings: cg.StaticChessboardSettings(
                colorScheme: appearance.colorScheme,
                pieceAssets: appearance.pieceAssets,
              ),
            ),
    );
  }
}

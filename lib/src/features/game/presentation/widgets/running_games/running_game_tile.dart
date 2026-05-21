import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/core/widgets/game/game_bet.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/user_tag.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';

class RunningGameTile extends HookConsumerWidget {
  const RunningGameTile({
    super.key,
    required this.gameState,
    required this.color,
  });

  final GameState gameState;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opponent = gameState.ownSide == GameSide.black
        ? gameState.lobbyGame!.whitePlayer!
        : gameState.lobbyGame!.blackPlayer!;

    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        context.go('/${gameState.id}');
      },
      child: DecoratedBox(
        decoration: BoxDecoration(color: color),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 80,
                width: 80,
                child: RawBoard(gameState: gameState, isPreview: true),
              ),
              const Spacer10(),
              Column(
                children: [
                  Row(
                    children: [
                      UserTag(user: opponent),
                      // const Spacer(),
                      GameVariantAndTimeLimit(game: gameState.lobbyGame!),
                      GameBet(bet: gameState.lobbyGame!.bet),
                    ],
                  ),
                  if (gameState.lastMove != null)
                    _LastMove(move: gameState.lastMove!),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LastMove extends StatelessWidget {
  const _LastMove({
    // ignore: unused_element
    required this.move,
  });

  final Move move;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(context.l10n.runningGameTile_madeMove),
        Text(
          ' ${move.number}. ',
          style: context.bodyMediumTextStyle!.copyWith(color: Colors.grey),
        ),
        Text(
          move.san ?? '',
          style: context.appText.algebraic.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}

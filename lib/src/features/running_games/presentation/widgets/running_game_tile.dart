import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

class RunningGameTile extends ConsumerWidget {
  const RunningGameTile({super.key, required this._gameState});

  final GameState _gameState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = _gameState.lobbyGame!;

    final opponentSide = (_gameState.ownSide ?? .white).opposite;

    final opponent = opponentSide == .white
        ? game.whitePlayer!
        : game.blackPlayer!;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context).pop();
          context.go('/${_gameState.id}');
        },
        child: Ink(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Palette.navy3,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Palette.line),
          ),
          child: Row(
            spacing: 12,
            children: [
              SizedBox(
                width: 56,
                child: BoardWithHands(
                  fen: _gameState.fen,
                  bottom: _gameState.ownSide ?? .white,
                  board: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      height: 56,
                      width: 56,
                      child: RawBoard(gameState: _gameState, isPreview: true),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  spacing: 2,
                  children: [
                    Row(
                      spacing: 6,
                      children: [
                        Text(opponent.nickname, style: AppText.bodyBold),
                        if (_gameState.isBotAt(opponentSide)) const BotBadge(),
                        UserRating(rating: opponent.rating ?? 1500),
                        const Spacer(),
                        CoinAmount(
                          amount: formatMoneyNoTrailingZeroes(game.bet),
                          size: 13,
                        ),
                      ],
                    ),
                    GameVariantAndTimeLimit(game: game),
                    if (_gameState.lastMove != null)
                      _LastMove(move: _gameState.lastMove!),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LastMove extends StatelessWidget {
  const _LastMove({required this._move});

  final Move _move;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '${context.t.runningGames.runningGameTile.madeMove} '),
          TextSpan(text: _move.san ?? '', style: context.appText.algebraic),
        ],
      ),
      style: AppText.status,
    );
  }
}

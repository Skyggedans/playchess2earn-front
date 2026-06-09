import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/blocks/create_game_form/shared.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/shared.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';

/// Bet summary and the primary action: when the stake exceeds the balance it
/// shows the shortfall and an add-funds prompt, otherwise the start button which
/// creates the game from the draft and navigates to it.
class StartGameSection extends HookConsumerWidget {
  const StartGameSection({
    super.key,
    required this.game,
    required this.balance,
    required this.onAddFunds,
  });

  final Game game;
  final double balance;
  final VoidCallback onAddFunds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final creating = useState(false);
    final amount = betAmount(game);
    final insufficient = amount > balance;

    Future<void> submit() async {
      if (creating.value) {
        return;
      }

      creating.value = true;

      try {
        final created = await ref
            .read(lobbyControllerProvider.notifier)
            .createGame(game.copyWith(type: .public));

        if (context.mounted) {
          context.go('/${created.id}');
        }
      } catch (_) {
        if (context.mounted) {
          creating.value = false;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.t.home.cg.createError)),
          );
        }
      }
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.t.home.cg.yourBet,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Palette.inkDim),
              ),
            ),
            const SizedBox(width: 8),
            CoinAmount(
              amount: '$amount',
              size: 15,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 11),
        if (insufficient)
          _InsufficientNotice(
            shortfall: (amount - balance).toStringAsFixed(0),
            onAddFunds: onAddFunds,
          )
        else
          GoldButton(
            onPressed: creating.value ? null : submit,
            expand: true,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              creating.value
                  ? context.t.home.cg.creating
                  : context.t.home.cg.start,
            ),
          ),
      ],
    );
  }
}

class _InsufficientNotice extends StatelessWidget {
  const _InsufficientNotice({
    required this.shortfall,
    required this.onAddFunds,
  });

  final String shortfall;
  final VoidCallback onAddFunds;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFFB3A2);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.redFill16,
        borderRadius: const BorderRadius.all(Radius.circular(11)),
        border: Border.all(color: const Color(0x66FD6746)),
      ),
      child: Row(
        children: [
          Icon(homeIcon('bolt'), size: 16, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                Text(
                  '${context.t.home.cg.needPrefix} ',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                Coin(size: 12, color: accent),
                Text(
                  ' $shortfall ${context.t.home.cg.needSuffix}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
          BlueButton(
            onPressed: onAddFunds,
            child: Text(context.t.lobby.balanceCard.addFunds),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/presentation/extensions.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// Bet summary and the primary action: when the stake exceeds the balance it
/// shows the shortfall and an add-funds prompt, otherwise the start button which
/// creates the game from the draft and navigates to it.
class StartGameSection extends HookConsumerWidget {
  const StartGameSection({
    super.key,
    required this._game,
    required this._balance,
    required this._onAddFunds,
  });

  final Game _game;
  final double _balance;
  final ValueChanged<double?> _onAddFunds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final creating = useState(false);
    final amount = _game.betAmount;
    final isInsufficient = amount > _balance;

    Future<void> submit() async {
      if (creating.value) {
        return;
      }

      creating.value = true;

      // Resolved before navigating: the messenger belongs to the app shell and
      // outlives this widget, whereas `context` stops being usable the moment
      // the router swaps the page in.
      final messenger = ScaffoldMessenger.of(context);

      try {
        final created = await ref
            .read(createGameControllerProvider.notifier)
            .create(_game);

        if (context.mounted) {
          final position = created.position;

          // Where it landed, when the server said — the row's rank is what
          // decides how long it waits, and "waiting for an opponent" alone left
          // the one number that predicts that unsaid. Falls back to the plain
          // sentence rather than guessing a place.
          final confirmation = position == null
              ? context.t.home.cg.created
              : context.t.home.cg.createdAt(pos: position);

          context.go('/${created.id}');

          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(confirmation)));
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

    /// Hands the draft off to the pre-game screen, which reads it from
    /// [newGameDraftProvider] and enters the queue. Deliberately not a second
    /// creation path: an automatic pairing is not a board posting, and the two
    /// must not both write a lobby row.
    void findOpponent() {
      ref.read(newGameDraftProvider.notifier).update(_game);

      const PlayRoute().go(context);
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
                style: AppText.caption,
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
        if (isInsufficient)
          _InsufficientNotice(
            shortfall: amount - _balance,
            onAddFunds: _onAddFunds,
          )
        else ...[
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
          const SizedBox(height: 9),
          GhostButton(
            onPressed: creating.value ? null : findOpponent,
            expand: true,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(context.t.matchmaking.entry.quickPair),
          ),
        ],
      ],
    );
  }
}

class _InsufficientNotice extends StatelessWidget {
  const _InsufficientNotice({
    required this._shortfall,
    required this._onAddFunds,
  });

  final double _shortfall;
  final ValueChanged<double?> _onAddFunds;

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
          Icon(Icons.bolt, size: 16, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                Text(
                  '${context.t.home.cg.needPrefix} ',
                  style: AppText.captionMedium.copyWith(color: accent),
                ),
                Coin(size: 12, color: accent),
                Flexible(
                  child: Text(
                    ' ${_shortfall.toStringAsFixed(0)} '
                    '${context.t.home.cg.needSuffix}',
                    overflow: TextOverflow.ellipsis,
                    style: AppText.captionMedium.copyWith(color: accent),
                  ),
                ),
              ],
            ),
          ),
          BlueButton(
            onPressed: () => _onAddFunds(_shortfall),
            child: Text(context.t.lobby.balanceCard.addFunds),
          ),
        ],
      ),
    );
  }
}

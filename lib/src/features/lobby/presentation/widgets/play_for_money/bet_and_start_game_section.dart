import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

class BetAndStartGameSection extends HookConsumerWidget {
  const BetAndStartGameSection({
    // ignore: unused_element
    super.key,
    required this.game,
  });

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isInProgress = useState(false);

    return Container(
      color: context.appColors.primarySwatch.shade800,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.t.lobby.randomPlayCard.yourBet,
                  style: context.bodyMediumTextStyle!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(game.bet.toString(), style: context.titleMediumTextStyle!),
              const Spacer6(),
              const Icon(Boxicons.bx_dollar_circle, size: 20),
            ],
          ),
          const Spacer10(),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: !isInProgress.value
                  ? () => _handleStartGame(context, ref, isInProgress)
                  : null,
              style: context.theme.filledButtonTheme.style!.copyWith(
                backgroundColor: WidgetStatePropertyAll(
                  context.appColors.backgroundSwatch.shade700,
                ),
                foregroundColor: const WidgetStatePropertyAll(Colors.white),
              ),
              child: !isInProgress.value
                  ? Text(context.t.lobby.randomPlayCard.startBattle)
                  : const SizedBox(
                      height: 30,
                      width: 30,
                      child: CircularProgressIndicator(),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleStartGame(
    BuildContext context,
    WidgetRef ref,
    ValueNotifier<bool> blocker,
  ) async {
    final authUser = ref.read(currentUserProvider).value;

    if (authUser == null) {
      const SignInRoute().push<void>(context);

      return;
    }

    blocker.value = true;

    try {
      await ref.read(lobbyControllerProvider.notifier).createGame(game);
    } finally {
      blocker.value = false;
    }
  }
}

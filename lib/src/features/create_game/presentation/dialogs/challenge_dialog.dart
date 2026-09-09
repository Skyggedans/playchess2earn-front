import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/responsible/integration/refusal_adapter.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/presentation/extensions.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// Opens the challenge dialog aimed at [nickname]. Resolves when it closes.
Future<void> showChallengeDialog(
  BuildContext context, {
  required String nickname,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => ChallengeDialog(nickname: nickname),
  );
}

/// A compact create-game form for challenging [nickname] directly: stake,
/// variant + side and time control. Submitting sends the challenge — the
/// opponent gets a notification and the game starts only when they accept.
class ChallengeDialog extends HookConsumerWidget {
  const ChallengeDialog({super.key, required this.nickname});

  final String nickname;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = useState(Game.smartDefaults());
    final isSending = useState(false);
    final balance =
        ref.watch(walletBalanceProvider).asData?.value.availableUsd ?? 0;

    final isInsufficient = draft.value.betAmount > balance;

    // This dialog sits on the root navigator and the deposit modal on the
    // shell one, so it has to close before the modal is pushed — otherwise the
    // modal opens behind it.
    //
    // The balance card asks with no stake in mind, so it names no shortfall;
    // this dialog knows one whenever the draft outruns the balance, and pre-
    // fills the deposit with it.
    void addFunds(double? shortfall) {
      final prefill =
          shortfall ??
          (isInsufficient ? draft.value.betAmount - balance : null);

      Navigator.of(context).pop();

      WalletDepositRoute(amount: prefill).push<void>(context);
    }

    Future<void> submit() async {
      if (isSending.value) return;

      isSending.value = true;

      try {
        await ref
            .read(createGameControllerProvider.notifier)
            .createChallenge(draft.value, nickname: nickname);

        if (context.mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.t.home.cg.challengeSent(nickname: nickname),
              ),
            ),
          );
        }
      } catch (error) {
        if (context.mounted) {
          isSending.value = false;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                responsibleRefusalText(context, error) ??
                    context.t.home.cg.challengeError,
              ),
            ),
          );
        }
      }
    }

    return Dialog(
      backgroundColor: Palette.navy2,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.brLg,
        side: const BorderSide(color: Palette.line),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            spacing: 16,
            children: [
              _DialogHeader(nickname: nickname),
              BalanceAndStakeSection(
                game: draft.value,
                onGameUpdated: (game) => draft.value = game,
                balance: balance,
                onAddFunds: addFunds,
              ),
              ModeAndSideSection(
                game: draft.value,
                onGameUpdated: (game) => draft.value = game,
              ),
              TimeControlSection(
                game: draft.value,
                onGameUpdated: (game) => draft.value = game,
              ),
              GoldButton(
                onPressed: isSending.value || isInsufficient ? null : submit,
                expand: true,
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  isSending.value
                      ? context.t.home.cg.challengeSending
                      : context.t.home.cg.challengeSend,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogHeader extends StatelessWidget {
  const _DialogHeader({required this.nickname});

  final String nickname;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            context.t.home.cg.challengeTitle(nickname: nickname),
            overflow: .ellipsis,
            style: AppText.display.copyWith(fontSize: 19),
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close, size: 18, color: Palette.inkDim),
        ),
      ],
    );
  }
}

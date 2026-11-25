import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/domain/fair_play_default.dart';
import 'package:playchess2earn/src/features/create_game/presentation/extensions.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/lobby/integration/challenges.dart';
import 'package:playchess2earn/src/features/recording/integration/capture_adapter.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/responsible/integration/refusal_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// Opens the challenge dialog aimed at [nickname]. Resolves when it closes.
Future<void> showChallengeDialog(
  BuildContext context, {
  required String nickname,
}) {
  // The dialog mounts in the root view, outside the shell's inherited widgets
  // (Flutter 3.44), so what it needs to talk to the app comes from the context
  // that opens it.
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);

  return showDialog<void>(
    context: context,
    builder: (_) => ChallengeDialog(
      nickname: nickname,
      messenger: messenger,
      router: router,
    ),
  );
}

/// A compact create-game form for challenging [nickname] directly: stake,
/// variant + side, time control and fair play. Submitting sends the challenge
/// — the opponent gets a notification and the game starts only when they
/// accept.
///
/// Fair play follows the form's rule: Full once staked and Off while free,
/// until the challenger picks one, which no stake edit moves again. A Full
/// challenge asks for the screen, the camera and the microphone in the press,
/// before anything is sent, and the grant is held for the challenge while it
/// waits for an answer.
///
/// A guest opens it too, from the players board and from a public profile, and
/// has no account to challenge from: Send takes them to sign-in, which brings
/// them back to the page underneath, before the browser is asked for anything.
class ChallengeDialog extends HookConsumerWidget {
  const ChallengeDialog({
    super.key,
    required this.nickname,
    required this.messenger,
    required this.router,
  });

  final String nickname;
  final ScaffoldMessengerState messenger;
  final GoRouter router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Free play only where real money is off — a region that allows no stakes,
    // or the Telegram Mini App (EG-849) — as the lobby form already is.
    final isFreePlayOnly = !ref.watch(isRealMoneyAllowedProvider);
    final draft = useState(_freshChallenge(isFreePlayOnly: isFreePlayOnly));

    // Whether Off or Full is the challenger's own pick, which from then on no
    // longer follows the stake — the form's draft keeps the same flag.
    final isFairPlayChosen = useRef(false);

    final isSending = useState(false);
    final isSignedIn = ref.watch(currentUserProvider).value != null;
    final balanceAsync = ref.watch(walletBalanceProvider);

    // Null until the wallet has answered. A balance on its way is not a zero:
    // judged as one, every staked challenge read as short and Send stayed dead
    // until it arrived (EG-771).
    final balance = balanceAsync.value?.availableUsd;
    final isBalanceFailed =
        balance == null && balanceAsync.hasError && !balanceAsync.isLoading;

    // Only a signed-in challenger's stake is judged against the balance: a
    // free challenge has nothing to cover, and a guest's Send goes to sign-in.
    final isFundsJudged = isSignedIn && draft.value.betAmount > 0;
    final isBalancePending =
        isFundsJudged && balance == null && !isBalanceFailed;

    final isInsufficient =
        isFundsJudged && (balance == null || draft.value.betAmount > balance);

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
          (isInsufficient && balance != null
              ? draft.value.betAmount - balance
              : null);

      Navigator.of(context).pop();

      router.push<void>(WalletDepositRoute(amount: prefill).location);
    }

    // Until fair play is chosen, Full turns on as a stake is set and off as it
    // is taken back to zero; a new amount on the same side leaves it alone.
    void update(Game game) => draft.value = isFairPlayChosen.value
        ? game
        : withFairPlayDefault(draft.value, game);

    void chooseFairPlay(Game game) {
      isFairPlayChosen.value = true;
      draft.value = game;
    }

    void say(String message) =>
        messenger.showSnackBar(SnackBar(content: Text(message)));

    // Like the deposit modal, sign-in opens on the shell navigator, so the
    // dialog closes first. It returns the guest to the page under the dialog.
    void signIn() {
      final from = router.routerDelegate.currentConfiguration.uri.toString();

      Navigator.of(context).pop();

      router.go(SignInRoute(from: from).location);
    }

    Future<void> submit() async {
      if (isSending.value) return;

      // Before the grant: a guest is never asked for a screen, a camera or a
      // microphone for a challenge they cannot send.
      if (!isSignedIn) {
        signIn();

        return;
      }

      // Busy from the press, before the grant is asked for: a second press
      // while the picker is open must neither ask again nor be refused as a
      // second table.
      isSending.value = true;

      final game = draft.value;

      try {
        // Nothing is awaited before this: the screen is asked for first, in
        // the click's user activation.
        final seating = await ref
            .read(captureGrantProvider.notifier)
            .seat(
              isRecordable: game.recordable,
              // Read inside the call, once the grant is in: the controller is
              // autoDispose, and the browser's prompts can outlast it.
              call: (screenCapable) => ref
                  .read(createGameControllerProvider.notifier)
                  .createChallenge(
                    game,
                    nickname: nickname,
                    screenCapable: screenCapable,
                  ),
              seatOf: (created) => .waiting(created.id),
            );

        if (!context.mounted) return;

        switch (seating) {
          case CaptureSeatRefused(:final refusal):
            isSending.value = false;

            say(captureRefusalText(context, refusal));
          case CaptureSeated():
            Navigator.of(context).pop();

            say(context.t.home.cg.challengeSent(nickname: nickname));
        }
      } catch (error) {
        if (context.mounted) {
          isSending.value = false;

          say(
            fullTableHeldText(context, error) ??
                responsibleRefusalText(context, error) ??
                (isChallengeAlreadySent(error)
                    ? context.t.home.cg.challengeAlreadyWaiting(
                        nickname: nickname,
                      )
                    : context.t.home.cg.challengeError),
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
                onGameUpdated: update,
                balance: balance,
                onAddFunds: addFunds,
                isFreePlayOnly: isFreePlayOnly,
              ),
              if (isSignedIn && isBalanceFailed)
                _BalanceFailedLine(
                  onRetry: () => ref.invalidate(walletBalanceProvider),
                ),
              ModeAndSideSection(game: draft.value, onGameUpdated: update),
              TimeControlSection(game: draft.value, onGameUpdated: update),
              FairPlaySection(
                game: draft.value,
                // A tap here is the challenger's choice, which the stake must
                // not move again.
                onGameUpdated: chooseFairPlay,
                isScreenCapable: ref.watch(isScreenCaptureSupportedProvider),
              ),
              GoldButton(
                onPressed: isSending.value || isInsufficient ? null : submit,
                expand: true,
                // While the balance loads the label waits on a spinner; on a
                // failed read the line above offers the retry.
                isBusy: isBalancePending,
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

/// A fresh challenge: the form's starting terms, on the record when staked.
Game _freshChallenge({required bool isFreePlayOnly}) {
  final draft = Game.smartDefaults();
  final bet = isFreePlayOnly ? Money.fromNum(0, isoCode: 'USDT') : draft.bet;

  return draft.copyWith(bet: bet, recordable: !bet.isZero);
}

/// Says the balance could not be read, with the one way forward beside it.
class _BalanceFailedLine extends StatelessWidget {
  const _BalanceFailedLine({required this._onRetry});

  final VoidCallback _onRetry;

  @override
  Widget build(BuildContext context) {
    final cg = context.t.home.cg;

    return Row(
      children: [
        Expanded(
          child: Text(
            cg.challengeBalanceFailed,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ),
        const SizedBox(width: 10),
        GhostButton(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          onPressed: _onRetry,
          child: Text(cg.challengeBalanceRetry),
        ),
      ],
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

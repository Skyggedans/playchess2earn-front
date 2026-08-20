import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/steps/deposit_amount_step.dart';
import 'package:playchess2earn/src/features/wallet/presentation/steps/deposit_confirming_step.dart';
import 'package:playchess2earn/src/features/wallet/presentation/steps/deposit_outcome_steps.dart';
import 'package:playchess2earn/src/features/wallet/presentation/steps/deposit_pay_step.dart';
import 'package:playchess2earn/src/features/wallet/presentation/steps/deposit_success_step.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';

/// How often the open request is re-read. The chain monitors tick on a similar
/// cadence, so asking faster would only add load without arriving sooner.
const _pollInterval = Duration(seconds: 5);

/// States where nothing further will change on its own, so polling stops.
bool _isSettled(WalletDepositIntentState state) => switch (state) {
  .awaiting || .detected || .partial => false,
  _ => true,
};

/// The deposit flow: amount → waiting → confirming → credited, plus the ways it
/// can end differently.
///
/// The step is chosen by the request's state on the server, never by a local
/// counter. That is what makes a reload land the user back where they were —
/// which is why this stays behind a real route (`/wallet/deposit`) even though
/// it draws as a modal. Losing the address while the user is off in their
/// wallet app is the one thing this flow may not do.
///
/// No `Scaffold`: it renders inside a [DialogRoute], and a scaffold's background
/// would paint over the scrim. [DepositCard] already supplies the modal chrome.
///
/// [prefillUsd] seeds the amount field, so an "add funds" prompt that knows the
/// shortfall can ask for exactly that much instead of a generic default.
class WalletDepositDialog extends HookConsumerWidget {
  const WalletDepositDialog({super.key, this.prefillUsd});

  final double? prefillUsd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final networksAsync = ref.watch(walletNetworksProvider);
    final activeAsync = ref.watch(walletActiveDepositIntentsProvider);

    // Null until a request is open. Seeded from the server's open request so a
    // reload resumes rather than starting over.
    final intentId = useState<int?>(null);

    final resumed = activeAsync.asData?.value;

    useEffect(() {
      if (intentId.value == null && resumed != null && resumed.isNotEmpty) {
        intentId.value = resumed.first.id;
      }

      return null;
    }, [resumed]);

    final networks = networksAsync.asData?.value;

    if (networksAsync.hasError) {
      return DepositCard(child: PfMuted(context.t.wallet.deposit.cantLoad));
    }

    if (networks == null || activeAsync.isLoading) {
      return const Center(child: PfSpinner());
    }

    if (networks.isEmpty) {
      return DepositCard(child: PfMuted(context.t.wallet.deposit.noNetworks));
    }

    final id = intentId.value;

    return id == null
        ? DepositCard(
            child: DepositAmountStep(
              networks: networks,
              prefillUsd: prefillUsd,
              onOpened: (intent) => intentId.value = intent.id,
            ),
          )
        : _OpenDeposit(id: id, onStartOver: () => intentId.value = null);
  }
}

/// Polls one open request and draws whichever step its state calls for.
class _OpenDeposit extends HookConsumerWidget {
  const _OpenDeposit({required this.id, required this.onStartOver});

  final int id;
  final VoidCallback onStartOver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final intentAsync = ref.watch(walletDepositIntentProvider(id));
    final intent = intentAsync.asData?.value;

    final isSettled = intent != null && _isSettled(intent.state);

    useInterval(() {
      if (isSettled) return;

      ref.invalidate(walletDepositIntentProvider(id));
    }, _pollInterval);

    // The moment it settles the money has moved, so every read of the balance
    // and the history is stale. `walletDeposits` had no invalidator at all
    // before this.
    useEffect(() {
      if (!isSettled) return null;

      ref.read(walletActionsProvider.notifier).depositSettled();

      return null;
    }, [isSettled]);

    if (intent == null) {
      return intentAsync.hasError
          ? DepositCard(child: PfMuted(context.t.wallet.deposit.cantLoad))
          : const Center(child: PfSpinner());
    }

    void done() => Navigator.of(context).maybePop();

    void createGame() => const HomeRoute().go(context);

    return DepositCard(
      child: switch (intent.state) {
        .awaiting => DepositPayStep(intent: intent),
        .detected => DepositConfirmingStep(intent: intent),
        .matched || .overpaid => DepositSuccessStep(
          intent: intent,
          onDone: done,
          onCreateGame: createGame,
        ),
        .partial => DepositUnderpaidStep(intent: intent, onDone: done),
        .expired => DepositExpiredStep(
          intent: intent,
          onStartOver: onStartOver,
        ),
        .rejected => DepositRejectedStep(
          intent: intent,
          onStartOver: onStartOver,
        ),
        .cancelled || .superseded => DepositClosedStep(
          isSuperseded: intent.state == .superseded,
          onStartOver: onStartOver,
        ),
        // A state this build predates. The request is still real and the money
        // is still credited, so the address is what matters here.
        .unknown => DepositPayStep(intent: intent),
      },
    );
  }
}

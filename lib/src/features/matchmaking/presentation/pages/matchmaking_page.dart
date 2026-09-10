import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/integration/draft.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/matchmaking_phase.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/escrow_card.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/match_found_card.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/matchmaking_stage.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/searching_card.dart';
import 'package:playchess2earn/src/features/responsible/integration/refusal_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// The pre-game screen: searching → opponent found → stake escrowed.
///
/// One route for all three, because they are one continuous wait — the card in
/// the middle changes, the blurred board behind it does not.
///
/// Landing here with no search running starts one from the create-game draft,
/// which is what the "Find an opponent" button on the home form relies on. A
/// reload is therefore safe: the server is asked first, and only a genuinely
/// idle player begins a new search.
class MatchmakingPage extends HookConsumerWidget {
  const MatchmakingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(matchmakingControllerProvider);
    final isBusy = useState(false);

    _useAutoStart(ref, state, isBusy);
    _useMatchedRedirect(context, ref, state);

    Future<bool> run(Future<void> Function() action) async {
      if (isBusy.value) return false;

      isBusy.value = true;

      try {
        await action();

        return true;
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                responsibleRefusalText(context, error) ??
                    context.t.matchmaking.errors.failed,
              ),
            ),
          );
        }

        return false;
      } finally {
        // A confirmed match redirects mid-flight, so this can land after the
        // page is gone — and a hook's state is disposed with its widget.
        if (context.mounted) isBusy.value = false;
      }
    }

    Future<void> leave() async {
      final hasLeft = await run(
        () => ref.read(matchmakingControllerProvider.notifier).cancel(),
      );

      // Only on success. Going home from a failed cancel is how a seek the
      // server still holds becomes one nobody can see, let alone withdraw.
      if (hasLeft && context.mounted) const HomeRoute().go(context);
    }

    return MatchmakingStage(
      child: switch (state) {
        AsyncError() => _Failed(onLeave: leave),
        AsyncData(value: final data) => _Card(
          state: data,
          isBusy: isBusy.value,
          onLeave: leave,
          onAccept: (id) async {
            final hasAccepted = await run(
              () => ref.read(matchmakingControllerProvider.notifier).accept(id),
            );

            // The stake has just moved into escrow, and the header's locked
            // figure would otherwise stay stale until the next page load —
            // right through the wait for the opponent, which is exactly when
            // somebody looks at it.
            if (hasAccepted) ref.invalidate(walletBalanceProvider);
          },
          onDecline: (id) => run(
            () => ref.read(matchmakingControllerProvider.notifier).decline(id),
          ),
        ),
        _ => const _Connecting(),
      },
    );
  }

  /// Starts a search when the player arrives idle — the create-game form hands
  /// off by navigating here, and re-posting the draft on every rebuild would
  /// queue them repeatedly.
  void _useAutoStart(
    WidgetRef ref,
    AsyncValue<MatchmakingState> state,
    ValueNotifier<bool> isBusy,
  ) {
    final hasStarted = useRef(false);

    useEffect(() {
      if (hasStarted.value || state is! AsyncData<MatchmakingState>) {
        return null;
      }

      if (state.value.phase.isActive) {
        hasStarted.value = true;

        return null;
      }

      hasStarted.value = true;
      isBusy.value = true;

      final draft = ref.read(newGameDraftProvider);

      // The request outlives this effect whenever the page is left — or torn
      // down — before it answers, and a hook's state is disposed with the
      // widget. Writing to it afterwards throws.
      var isDisposed = false;

      ref
          .read(matchmakingControllerProvider.notifier)
          .start(draft)
          .whenComplete(() {
            if (!isDisposed) isBusy.value = false;
          });

      return () => isDisposed = true;
    }, [state]);
  }

  /// Leaves for the game the moment both stakes are confirmed. The balance pill
  /// is stale by then — the stake has moved into escrow — so it is refetched on
  /// the way out.
  void _useMatchedRedirect(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<MatchmakingState> state,
  ) {
    final gameId = state.value?.gameId;

    useEffect(() {
      if (state.value?.phase != MatchmakingPhase.matched || gameId == null) {
        return null;
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;

        ref.invalidate(walletBalanceProvider);
        GameRoute(gameId).go(context);
      });

      return null;
    }, [gameId, state.value?.phase]);
  }
}

class _Card extends ConsumerWidget {
  const _Card({
    required this.state,
    required this.isBusy,
    required this.onLeave,
    required this.onAccept,
    required this.onDecline,
  });

  final MatchmakingState state;
  final bool isBusy;
  final VoidCallback onLeave;
  final void Function(String pairingId) onAccept;
  final void Function(String pairingId) onDecline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final criteria = state.criteria;
    final pairing = state.pairing;

    // Idle and matched both mean there is nothing to decide here: the first is
    // the instant before the auto-start lands, the second the instant before
    // the redirect fires.
    if (criteria == null) {
      return const _Connecting();
    }

    if (pairing == null) {
      return SearchingCard(
        criteria: criteria,
        pool: state.pool,
        isBusy: isBusy,
        onCancel: onLeave,
      );
    }

    if (state.phase == .awaitingOpponent) {
      return EscrowCard(
        criteria: criteria,
        pairing: pairing,
        isBusy: isBusy,
        onCancel: onLeave,
      );
    }

    return MatchFoundCard(
      criteria: criteria,
      pairing: pairing,
      you: ref.watch(currentUserProvider).value,
      isBusy: isBusy,
      onAccept: () => onAccept(pairing.id),
      onDecline: () => onDecline(pairing.id),
    );
  }
}

class _Connecting extends StatelessWidget {
  const _Connecting();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 120),
      child: CircularProgressIndicator(),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this._onLeave});

  final VoidCallback _onLeave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.matchmaking.errors;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: SurfaceCard(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: .min,
          spacing: 18,
          children: [
            Text(l10n.failed, style: AppText.bodyDim, textAlign: .center),
            GhostButton(
              expand: true,
              onPressed: _onLeave,
              child: Text(context.t.matchmaking.searching.cancel),
            ),
          ],
        ),
      ),
    );
  }
}

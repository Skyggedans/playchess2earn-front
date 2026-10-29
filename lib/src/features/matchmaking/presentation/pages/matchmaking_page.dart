import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/create_game/integration/draft.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/matchmaking_phase.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/escrow_card.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/match_found_card.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/matchmaking_stage.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/searching_card.dart';
import 'package:playchess2earn/src/features/recording/integration/capture_adapter.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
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
///
/// A recorded search runs on the capture the Find an opponent click was
/// granted: it declares the screen that grant carries, holds the grant while
/// it looks, and hands it to the game it finds; a search that ends without
/// finding one, wherever it was ended, lets it go. A recorded draft that
/// arrives with no grant to run on goes back to the form, which asks; a search
/// whose screen share stops is left for the player and sends them home.
class MatchmakingPage extends HookConsumerWidget {
  const MatchmakingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(matchmakingControllerProvider);
    final isBusy = useState(false);

    _useAutoStart(context, ref, state, isBusy);
    _useMatchedRedirect(context, ref, state);
    _useEndedSearchRelease(ref, state);

    // The capture left the search already; the shell says why.
    ref.listen(captureWithdrawnProvider, (_, withdrawal) {
      if (withdrawal == .search) const HomeRoute().go(context);
    });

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
      // Read before the cancel: the page can be gone by the time it answers.
      final grants = ref.read(captureGrantProvider.notifier);

      final hasLeft = await run(
        () => ref.read(matchmakingControllerProvider.notifier).cancel(),
      );

      // Only on success. Going home from a failed cancel is how a seek the
      // server still holds becomes one nobody can see, let alone withdraw.
      if (!hasLeft) return;

      // Nothing is looking for a game any more, so a recorded search's
      // capture has no seat left to wait for.
      unawaited(grants.releaseSearch());

      if (context.mounted) const HomeRoute().go(context);
    }

    return MatchmakingStage(
      child: switch (state) {
        AsyncError(:final error) => _Failed(error: error, onLeave: leave),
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
  ///
  /// A recorded draft searches on the grant the Find an opponent click left
  /// pending, and declares the screen it carries. The search started holds the
  /// grant for itself; one the server refused lets it go. Both land on the
  /// app's own grant notifier, captured before the request, so they happen even
  /// when the page is gone by the time the server answers. A page left before
  /// any search started lets a pending grant go with it, and one that lands in
  /// a search already running settles it there.
  void _useAutoStart(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<MatchmakingState> state,
    ValueNotifier<bool> isBusy,
  ) {
    final hasStarted = useRef(false);

    // Keyed on nothing, so the cleanup runs only when the page goes: the
    // auto-start's own effect is cleaned up on every state change, the
    // server's first answer included, and would let the grant go before the
    // search it was asked for. Let go in a microtask, since no provider may
    // change while the tree is being torn down.
    useEffect(() {
      final grants = ref.read(captureGrantProvider.notifier);

      return () {
        if (!hasStarted.value) unawaited(Future.microtask(grants.abandon));
      };
    }, const []);

    useEffect(() {
      if (hasStarted.value || state is! AsyncData<MatchmakingState>) {
        return null;
      }

      if (state.value.phase.isActive) {
        hasStarted.value = true;
        _settleGrantOfRunningSearch(context, ref, state.value);

        return null;
      }

      hasStarted.value = true;

      final draft = ref.read(newGameDraftProvider);
      final grants = ref.read(captureGrantProvider.notifier);
      final grant = draft.recordable ? ref.read(captureGrantProvider) : null;

      // The screen can only be asked for in a click, and this page has none.
      if (draft.recordable && grant?.seat is! PendingCaptureSeat) {
        _sendBackToForm(context);

        return null;
      }

      isBusy.value = true;

      Future<void> search() async {
        final isSearching = await ref
            .read(matchmakingControllerProvider.notifier)
            .start(draft, screenCapable: grant?.isScreenCapable);

        if (grant == null) return;

        if (isSearching) {
          grants.holdFor(const .searching());
        } else {
          await grants.abandon();
        }
      }

      // The request outlives this effect whenever the page is left — or torn
      // down — before it answers, and a hook's state is disposed with the
      // widget. Writing to it afterwards throws.
      var isDisposed = false;

      unawaited(
        search().whenComplete(() {
          if (!isDisposed) isBusy.value = false;
        }),
      );

      return () => isDisposed = true;
    }, [state]);
  }

  /// Settles a grant the Find an opponent click left pending when the page
  /// lands in a search already running — one a reload left on the server, or
  /// one left running behind the page — which starts nothing here.
  ///
  /// A recorded search holds it, as one this page started would, so the game
  /// it finds takes it. Any other search has no use for it, and it is let go
  /// rather than keep the camera, the microphone and the screen shared with
  /// nothing to take them. After the frame, since this runs while the page
  /// builds and no provider may change then; registered ahead of the matched
  /// redirect's own callback, so a search found already matched hands the
  /// grant on.
  static void _settleGrantOfRunningSearch(
    BuildContext context,
    WidgetRef ref,
    MatchmakingState search,
  ) {
    if (ref.read(captureGrantProvider)?.seat is! PendingCaptureSeat) return;

    final grants = ref.read(captureGrantProvider.notifier);
    final isRecorded = search.criteria?.recordable ?? false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isRecorded && context.mounted) {
        grants.holdFor(const .searching());
      } else {
        unawaited(grants.abandon());
      }
    });
  }

  /// Sends a recorded draft that arrived with no grant to run on — a reload,
  /// a typed address, a table already holding the capture — back to the form,
  /// whose Find an opponent asks for it in the click.
  static void _sendBackToForm(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;

      AppSnack.of(context).error(context.t.matchmaking.errors.captureNeeded);
      const HomeRoute().go(context);
    });
  }

  /// Leaves for the game the moment both stakes are confirmed. The balance pill
  /// is stale by then — the stake has moved into escrow — so it is refetched on
  /// the way out.
  ///
  /// A recorded search's capture belongs to the game it found from here on, so
  /// that game's room takes it. A search this page did not start — a reload
  /// landed in it — holds nothing unless the click that led here left a grant
  /// for it; with nothing held, nothing is handed on.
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

        if (ref.read(captureGrantProvider)?.seat is SearchingCaptureSeat) {
          ref.read(captureGrantProvider.notifier).holdFor(.seated(gameId));
        }

        ref.invalidate(walletBalanceProvider);
        GameRoute(gameId).go(context);
      });

      return null;
    }, [gameId, state.value?.phase]);
  }

  /// Lets a grant held for a search go once the server says the player is not
  /// searching: the search ended without this page's own Leave — canceled from
  /// another tab or device, dropped by the server — or ended behind the page
  /// before it was opened again. Nothing else would let it go: the matched
  /// redirect only hands a grant on, and a grant held for a seat refuses every
  /// later Full table, so the screen would stay shared, and each Full press be
  /// refused, for the rest of the session.
  ///
  /// Only a grant already held for a search when the idle answer arrives: the
  /// one a search this page is about to start is still pending then. After the
  /// frame, since this runs while the page builds and no provider may change
  /// then.
  void _useEndedSearchRelease(
    WidgetRef ref,
    AsyncValue<MatchmakingState> state,
  ) {
    final isIdle =
        state is AsyncData<MatchmakingState> && state.value.phase == .idle;

    useEffect(() {
      if (!isIdle ||
          ref.read(captureGrantProvider)?.seat is! SearchingCaptureSeat) {
        return null;
      }

      final grants = ref.read(captureGrantProvider.notifier);

      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(grants.releaseSearch()),
      );

      return null;
    }, [isIdle]);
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

/// A search that never started. A server that refused it because the player
/// already holds a recorded table says so in its own words.
class _Failed extends StatelessWidget {
  const _Failed({required this._error, required this._onLeave});

  final Object _error;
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
            Text(
              fullTableHeldText(context, _error) ?? l10n.failed,
              style: AppText.bodyDim,
              textAlign: .center,
            ),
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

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
import 'package:playchess2earn/src/features/matchmaking/domain/entities/bot_game_terms.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/matchmaking_phase.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/dialogs/bot_level_dialog.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/matchmaking_limits.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/escrow_card.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/match_found_card.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/matchmaking_stage.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/no_opponent_card.dart';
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
///
/// Neither wait is open-ended (EG-764). A search that finds nobody within
/// [matchmakingSearchLimit] is called off on the server and says so, offering
/// the same search again or the lobby; a page with no answer from matchmaking
/// within [matchmakingConnectLimit] says that, offering Try again and Leave.
class MatchmakingPage extends HookConsumerWidget {
  const MatchmakingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(matchmakingControllerProvider);
    final isBusy = useState(false);
    final hasFoundNobody = useState(false);
    final search = state.value;
    final criteria = search?.criteria;

    // The terms survive the search they belonged to, for the card that says
    // nobody was found on them.
    final lastCriteria = useRef<MatchmakingCriteria?>(null);

    if (criteria != null) lastCriteria.value = criteria;

    final restart = _useAutoStart(context, ref, state, isBusy);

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

    // The minute ran out with nobody found: the search is called off on the
    // server, as Cancel search would, and the page says so. A call-off that
    // failed leaves the search on screen, still cancellable by hand.
    Future<void> giveUp() async {
      final grants = ref.read(captureGrantProvider.notifier);

      hasFoundNobody.value = true;

      final hasCalledOff = await run(
        () => ref.read(matchmakingControllerProvider.notifier).cancel(),
      );

      if (!context.mounted) return;

      if (!hasCalledOff) {
        hasFoundNobody.value = false;

        return;
      }

      unawaited(grants.releaseSearch());
    }

    // The same draft once more. A recorded one asks for its capture in this
    // click, as the form's Find an opponent does: the one the search ran on
    // was let go with it.
    Future<void> searchAgain() async {
      final isRecordable = ref.read(newGameDraftProvider).recordable;

      if (isRecordable && !await askForSearchCapture(context, ref)) return;

      if (!context.mounted) return;

      hasFoundNobody.value = false;
      restart();
    }

    // Asks the server where the player stands again, and searches from there
    // as a fresh landing would.
    void retry() {
      hasFoundNobody.value = false;
      restart();
      ref.invalidate(matchmakingControllerProvider);
    }

    // A free search that found nobody may become a game against the
    // computer (EG-883): the level is picked in a dialog, and the game it
    // starts opens as a matched one does.
    Future<void> playComputer(MatchmakingCriteria criteria) async {
      final pick = await showBotLevelDialog(context, criteria: criteria);

      if (pick == null || !context.mounted) return;

      switch (pick) {
        case BotGameOpened(:final gameId, :final isExisting):
          if (isExisting) {
            AppSnack.of(
              context,
            ).confirm(context.t.matchmaking.errors.botActive);
          }

          GameRoute(gameId).go(context);
        case BotGameRefused(:final message):
          AppSnack.of(context).error(message);
      }
    }

    final isSearching = search?.phase == .searching && search?.pairing == null;

    final countdown = _useSearchLimit(
      isSearching: isSearching,
      onLapse: () => unawaited(giveUp()),
    );

    final isActive = search?.phase.isActive ?? false;

    return MatchmakingStage(
      // A value the controller is reloading over stays on screen: a socket
      // rebuilt under a running search asks the server again, and the search
      // has not stopped for it.
      child: switch (state) {
        AsyncError(:final error) => _Failed(
          message:
              fullTableHeldText(context, error) ??
              context.t.matchmaking.errors.failed,
          isBusy: isBusy.value,
          onRetry: retry,
          onLeave: leave,
        ),
        _ when hasFoundNobody.value && !isActive => NoOpponentCard(
          criteria: lastCriteria.value,
          isBusy: isBusy.value,
          onSearchAgain: () => unawaited(searchAgain()),
          onBrowseLobby: () => const HomeRoute().go(context),
          onPlayComputer: switch (lastCriteria.value) {
            final criteria? when criteria.isComputerPlayable => () => unawaited(
              playComputer(criteria),
            ),
            _ => null,
          },
        ),
        _ when search != null && criteria != null => _Card(
          state: search,
          criteria: criteria,
          countdown: isSearching ? countdown : null,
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
        _ => _Connecting(isBusy: isBusy.value, onRetry: retry, onLeave: leave),
      },
    );
  }

  /// Gives the search on screen [matchmakingSearchLimit] to find somebody,
  /// counted from the moment this page saw it searching, and calls [onLapse]
  /// when that runs out. An offer stops the count; a search the offer fell
  /// back to starts a fresh one.
  ///
  /// The returned countdown runs from 0 to 1 over the limit, for the searching
  /// card's "Gives up in".
  AnimationController _useSearchLimit({
    required bool isSearching,
    required VoidCallback onLapse,
  }) {
    final countdown = useAnimationController(duration: matchmakingSearchLimit);
    final lapse = useRef(onLapse)..value = onLapse;

    useEffect(() {
      void onStatus(AnimationStatus status) {
        if (status == .completed) lapse.value();
      }

      countdown.addStatusListener(onStatus);

      return () => countdown.removeStatusListener(onStatus);
    }, [countdown]);

    useEffect(() {
      if (isSearching) {
        unawaited(countdown.forward(from: 0));
      } else {
        countdown.stop();
      }

      return null;
    }, [isSearching]);

    return countdown;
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
  ///
  /// Returns the way to do it all again — Search again, Try again — as if the
  /// page had just been landed on: the next idle answer starts the draft.
  VoidCallback _useAutoStart(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<MatchmakingState> state,
    ValueNotifier<bool> isBusy,
  ) {
    final hasStarted = useRef(false);
    final attempt = useState(0);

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
    }, [state, attempt.value]);

    return () {
      hasStarted.value = false;
      attempt.value++;
    };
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

/// The card for the stage the search is at: searching, an offer on the table,
/// or the stake escrowed waiting on the opponent.
class _Card extends ConsumerWidget {
  const _Card({
    required this._state,
    required this._criteria,
    required this._countdown,
    required this._isBusy,
    required this._onLeave,
    required this._onAccept,
    required this._onDecline,
  });

  final MatchmakingState _state;
  final MatchmakingCriteria _criteria;
  final Animation<double>? _countdown;
  final bool _isBusy;
  final VoidCallback _onLeave;
  final void Function(String pairingId) _onAccept;
  final void Function(String pairingId) _onDecline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pairing = _state.pairing;

    if (pairing == null) {
      return SearchingCard(
        criteria: _criteria,
        pool: _state.pool,
        isBusy: _isBusy,
        onCancel: _onLeave,
        countdown: _countdown,
      );
    }

    if (_state.phase == .awaitingOpponent) {
      return EscrowCard(
        criteria: _criteria,
        pairing: pairing,
        isBusy: _isBusy,
        onCancel: _onLeave,
      );
    }

    return MatchFoundCard(
      criteria: _criteria,
      pairing: pairing,
      you: ref.watch(currentUserProvider).value,
      isBusy: _isBusy,
      onAccept: () => _onAccept(pairing.id),
      onDecline: () => _onDecline(pairing.id),
    );
  }
}

/// Waiting on matchmaking: for the server's first answer, the search the page
/// has just asked for, or the redirect a match is about to make.
///
/// Never for ever. Past [matchmakingConnectLimit] it says matchmaking is not
/// answering and offers Try again and Leave instead (EG-764); Try again gives
/// the next wait a fresh limit.
class _Connecting extends HookWidget {
  const _Connecting({
    required this._isBusy,
    required this._onRetry,
    required this._onLeave,
  });

  final bool _isBusy;
  final VoidCallback _onRetry;
  final VoidCallback _onLeave;

  @override
  Widget build(BuildContext context) {
    final hasLapsed = useState(false);

    useEffect(() {
      if (hasLapsed.value) return null;

      final timer = Timer(
        matchmakingConnectLimit,
        () => hasLapsed.value = true,
      );

      return timer.cancel;
    }, [hasLapsed.value]);

    if (hasLapsed.value) {
      return _Failed(
        message: context.t.matchmaking.errors.stalled,
        isBusy: _isBusy,
        onRetry: () {
          hasLapsed.value = false;
          _onRetry();
        },
        onLeave: _onLeave,
      );
    }

    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 120),
      child: CircularProgressIndicator(),
    );
  }
}

/// A search that never started, or a matchmaking that never answered, with
/// the way to try again and the way out. A server that refused the search
/// because the player already holds a recorded table says so in its own
/// words.
class _Failed extends StatelessWidget {
  const _Failed({
    required this._message,
    required this._isBusy,
    required this._onRetry,
    required this._onLeave,
  });

  final String _message;
  final bool _isBusy;
  final VoidCallback _onRetry;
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
            Text(_message, style: AppText.bodyDim, textAlign: .center),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: GhostButton(
                    expand: true,
                    onPressed: _isBusy ? null : _onLeave,
                    child: Text(
                      l10n.leave,
                      overflow: .ellipsis,
                      textAlign: .center,
                    ),
                  ),
                ),
                Expanded(
                  child: GoldButton(
                    expand: true,
                    onPressed: _isBusy ? null : _onRetry,
                    child: Text(
                      l10n.retry,
                      overflow: .ellipsis,
                      textAlign: .center,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

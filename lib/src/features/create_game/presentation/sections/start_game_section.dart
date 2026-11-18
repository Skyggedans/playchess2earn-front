import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/presentation/extensions.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/integration/providers.dart';
import 'package:playchess2earn/src/features/recording/integration/capture_adapter.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/responsible/integration/providers.dart';
import 'package:playchess2earn/src/features/responsible/integration/refusal_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// Bet summary and the primary action: when the stake exceeds the balance it
/// shows the shortfall and an add-funds prompt, otherwise the start button
/// which creates the game from the draft.
///
/// A balance still on its way is not a zero (EG-772): judged as one, every
/// staked game read "Need ◎10 more" until the wallet answered. While it loads
/// a staked Start waits on a small spinner and nothing is judged; a read that
/// failed says so with Try again. A free game has nothing to cover and never
/// waits on the balance.
///
/// Posting a game leaves the player where they are (`design/home.jsx:33-37`):
/// the confirmation names the place the row took, and that is a sentence about
/// the list underneath it. The lobby is also where the board comes to them when
/// an opponent sits down, so nothing is lost by not walking there now.
///
/// A guest sees the lobby too, and has neither a balance nor an account to post
/// under: both actions send them to sign-in, which returns them to the lobby,
/// and the shortfall — a sentence about a wallet they do not have — is not
/// shown to them.
///
/// A Full draft asks for the screen, the camera and the microphone in the
/// press itself, before anything is sent: the screen picker needs the click's
/// user activation. A source the browser refused sends nothing, keeps the
/// form as it is, and says beside the button what is missing and how to allow
/// it. Both actions stay dark from the press until the browser and the server
/// have both answered, so an impatient second press never asks twice.
class StartGameSection extends HookConsumerWidget {
  const StartGameSection({
    super.key,
    required this._game,
    required this._balance,
    required this._onAddFunds,
    this._onRetryBalance,
    this._stakeCapUsd,
    this._isStakeCapPlatform = false,
    this._onReviewLimits,
  });

  final Game _game;

  /// Null until the wallet has answered.
  final double? _balance;
  final ValueChanged<double?> _onAddFunds;

  /// Reads the balance again. Non-null only when the last read failed, which
  /// is how a null [_balance] tells a failure from a balance still loading.
  final VoidCallback? _onRetryBalance;

  /// The per-game cap in force, or null when there is none. The preset chips
  /// already lock above it; this is the same cap applied to the action, which
  /// is what a typed amount and a stale preset both walk past.
  final double? _stakeCapUsd;

  /// Whether the cap is the platform's rather than the player's own — one they
  /// can go and change, one they cannot.
  final bool _isStakeCapPlatform;

  final VoidCallback? _onReviewLimits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final creating = useState(false);

    // Find an opponent's own busy flag: it asks in its click too, and the
    // picker stays open for as long as the player takes.
    final isAsking = useState(false);

    // What the browser refused at the last press, said until the next one.
    final captureRefusal = useState<CaptureRefusal?>(null);

    final isBusy = creating.value || isAsking.value;
    final amount = _game.betAmount;
    final isSignedIn = ref.watch(currentUserProvider).value != null;
    final balance = _balance;

    // Only a signed-in player's stake is judged against the balance: a free
    // game has nothing to cover, and a guest's press goes to sign-in.
    final isBalanceUnknown = isSignedIn && amount > 0 && balance == null;
    final isBalanceFailed = isBalanceUnknown && _onRetryBalance != null;
    final isBalancePending = isBalanceUnknown && !isBalanceFailed;

    // What the stake needs beyond a known balance; null when it is covered.
    final shortfall = isSignedIn && balance != null && amount > balance
        ? (amount - balance).toDouble()
        : null;

    final cap = _stakeCapUsd;
    final isOverCap = cap != null && amount > cap;

    // The ten-minute breather the reality check offers. It only ever mattered
    // to money play, and until now it was raised and read by nothing: the
    // provider had no readers outside its own file.
    final pausedUntil = ref.watch(moneyPlayPauseProvider);

    final isPaused =
        amount > 0 &&
        pausedUntil != null &&
        pausedUntil.isAfter(DateTime.now());

    final isRefused = isOverCap || isPaused || isBalanceUnknown;

    void signIn() => SignInRoute(from: const HomeRoute().location).go(context);

    /// The whole waiting list, the new game among it, or null when the lobby
    /// cannot say within a moment. Held for the length of the read: the count
    /// is autoDispose, and the lobby beside the form is not guaranteed to be
    /// the one keeping it up.
    Future<int?> waitingTotal() async {
      final subscription = ref.listenManual(
        lobbyWaitingTotalProvider.future,
        (_, _) {},
      );

      try {
        return await subscription.read().timeout(const Duration(seconds: 2));
      } on Object {
        return null;
      } finally {
        subscription.close();
      }
    }

    Future<void> submit() async {
      if (creating.value || isAsking.value || isRefused) {
        return;
      }

      if (!isSignedIn) {
        signIn();

        return;
      }

      // Busy from the press, before the grant is asked for: a second press
      // while the picker is open must neither ask again nor be refused as a
      // second table.
      creating.value = true;
      captureRefusal.value = null;

      final game = _game;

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
                  .create(game, screenCapable: screenCapable),
              seatOf: (created) => .waiting(created.id),
            );

        if (!context.mounted) return;

        // The player stays here. The form goes back to offering the next
        // game, and the lobby beside it gains the row and the strip.
        creating.value = false;

        switch (seating) {
          case CaptureSeatRefused(:final refusal):
            captureRefusal.value = refusal;
          case CaptureSeated(result: final created):
            final position = created.position;

            // Out of how many (`design/home.jsx:35`): "#5" alone reads as
            // good news at any size. Asked only when there is a place to
            // count, and never allowed to hold the confirmation up for long.
            final total = position == null ? null : await waitingTotal();

            if (!context.mounted) return;

            // Where it landed, when the server said — the row's rank is what
            // decides how long it waits, and "waiting for an opponent" alone
            // left the one number that predicts that unsaid. Falls back to the
            // plain sentence rather than guessing a place.
            final confirmation = switch ((position, total)) {
              (null, _) => context.t.home.cg.created,
              (final pos?, null) => context.t.home.cg.createdAt(pos: pos),
              (final pos?, final of?) => context.t.home.cg.createdAtOf(
                pos: pos,
                // The count may predate a game posted since; a place is
                // never out of fewer games than its own number.
                total: max(of, pos),
              ),
            };

            AppSnack.of(context).confirm(confirmation);
        }
      } catch (error) {
        if (context.mounted) {
          creating.value = false;

          AppSnack.of(context).error(
            fullTableHeldText(context, error) ??
                responsibleRefusalText(context, error) ??
                context.t.home.cg.createError,
          );
        }
      }
    }

    /// Hands the draft off to the pre-game screen, which reads it from
    /// [newGameDraftProvider] and enters the queue. Deliberately not a second
    /// creation path: an automatic pairing is not a board posting, and the two
    /// must not both write a lobby row.
    ///
    /// A Full draft asks for its capture here, because the pre-game screen
    /// cannot: its search starts with no click behind it. The grant stays
    /// pending until the search is under way.
    Future<void> findOpponent() async {
      // Quick pair enters the queue with this very stake, so every reason the
      // board posting is refused refuses the pairing too.
      if (creating.value || isAsking.value || isRefused) return;

      if (!isSignedIn) {
        signIn();

        return;
      }

      captureRefusal.value = null;

      final game = _game;

      if (game.recordable) {
        isAsking.value = true;

        final grants = ref.read(captureGrantProvider.notifier);
        final outcome = await grants.request();

        if (!context.mounted) {
          // Nobody is left to take the search there: a grant asked for it is
          // let go rather than left sharing.
          unawaited(grants.abandon());

          return;
        }

        isAsking.value = false;

        if (outcome case CaptureRefused(:final refusal)) {
          captureRefusal.value = refusal;

          return;
        }
      }

      ref.read(newGameDraftProvider.notifier).update(game);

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
        if (shortfall != null)
          _InsufficientNotice(shortfall: shortfall, onAddFunds: _onAddFunds)
        else ...[
          if (_onRetryBalance case final onRetry? when isBalanceFailed)
            _RefusalNotice(
              message: context.t.home.cg.balanceFailed,
              actionLabel: context.t.home.cg.balanceRetry,
              onAction: onRetry,
            )
          else if (isOverCap)
            _RefusalNotice(
              message: _isStakeCapPlatform
                  ? context.t.responsible.createGame.aboveCapPlatform(
                      cap: '\$${cap.round()}',
                    )
                  : context.t.responsible.createGame.aboveCap(
                      cap: '\$${cap.round()}',
                    ),
              actionLabel: context.t.responsible.createGame.reviewLimits,
              onAction: _isStakeCapPlatform ? null : _onReviewLimits,
            )
          else if (isPaused)
            _RefusalNotice(
              message: context.t.responsible.createGame.breatherPaused(
                left: '${pausedUntil.difference(DateTime.now()).inMinutes + 1}',
              ),
            )
          // Said only while the draft still asks for a capture: switched to
          // Off, the sources it names are no longer needed.
          else if (captureRefusal.value case final refusal?
              when _game.recordable)
            _RefusalNotice(message: captureRefusalText(context, refusal)),
          GoldButton(
            onPressed: isBusy || isRefused ? null : submit,
            expand: true,
            // While the balance loads the label waits on a spinner; on a
            // failed read the notice above offers the retry.
            isBusy: isBalancePending,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              creating.value
                  ? context.t.home.cg.creating
                  : amount > 0
                  ? context.t.home.cg.start
                  : context.t.home.cg.startFree,
            ),
          ),
          const SizedBox(height: 9),
          GhostButton(
            onPressed: isBusy || isRefused ? null : findOpponent,
            expand: true,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(context.t.matchmaking.entry.quickPair),
          ),
        ],
      ],
    );
  }
}

/// Why both actions are dark, or why the last press went nowhere.
///
/// The stake cap and the breather darken Start the battle and Find an
/// opponent; a capture the browser refused leaves them live but sent nothing.
/// A CTA with no sentence beside it is a dead end either way — dark, or live
/// and failing on submit, the player is told nothing. [onAction] is null where
/// there is nothing to go and change: a cap the platform sets is not the
/// player's to review.
class _RefusalNotice extends StatelessWidget {
  const _RefusalNotice({
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: Palette.cautionFill12,
          borderRadius: const BorderRadius.all(Radius.circular(11)),
          border: Border.all(color: Palette.line),
        ),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              message,
              style: AppText.captionMedium.copyWith(color: Palette.caution),
            ),
            if (actionLabel case final label? when onAction != null) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: onAction,
                child: Text(
                  label,
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                ),
              ),
            ],
          ],
        ),
      ),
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

    final amount = formatCoinAmount(_shortfall);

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
          // One line of text with the coin inside it, rather than three
          // widgets in a row of which only the last could give way: the
          // prefix was sized to its natural width and overflowed the notice
          // by 24px on a 390px phone (EG-623).
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${context.t.home.cg.needPrefix} '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Coin(size: 12, color: accent),
                  ),
                  TextSpan(
                    text:
                        ' $amount '
                        '${context.t.home.cg.needSuffix}',
                  ),
                ],
              ),
              overflow: TextOverflow.ellipsis,
              style: AppText.captionMedium.copyWith(color: accent),
            ),
          ),
          const SizedBox(width: 10),
          // Names the amount it adds (`design/home-form.jsx:240`), which is
          // also what the deposit opens pre-filled with: "Add funds" left the
          // player to work out how much would let them play.
          BlueButton(
            onPressed: () => _onAddFunds(_shortfall),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${context.t.home.cg.addAndPlayPrefix} '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Coin(size: 12, color: Palette.ink),
                  ),
                  TextSpan(
                    text: ' $amount ${context.t.home.cg.addAndPlaySuffix}',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

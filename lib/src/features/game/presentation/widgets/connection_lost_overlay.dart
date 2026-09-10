import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/ring.dart';
import 'package:playchess2earn/src/features/game/application/game_connection.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/game_deadline.dart';

/// Below this the card drops the rule paragraph — on a phone-sized board there
/// is no room for it above the fold, and the countdown is the urgent part.
const double _compactWidth = Breakpoints.tinyPhone;

/// The board cover shown while this player's realtime connection is down.
///
/// Answers the money question first (the stake is in escrow, nothing is
/// settled), then shows how long is left before the game is lost — the earlier
/// of the disconnect grace window and the player's own clock — and what the app
/// is doing about it.
class ConnectionLostOverlay extends HookConsumerWidget {
  const ConnectionLostOverlay({
    super.key,
    required this._gameId,
    required this._gameState,
  });

  final String _gameId;
  final GameState _gameState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.connection.lost;
    final connection = ref.watch(gameConnectionProvider(_gameId));
    final now = useState(DateTime.now());

    useEffect(() {
      final timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        now.value = DateTime.now();
      });

      return timer.cancel;
    }, const []);

    final deadline = gameDeadline(
      gameState: _gameState,
      offlineSince: connection.offlineSince,
    );

    final stake = _gameState.lobbyGame?.bet;
    final hasStake = stake != null && !stake.isZero;

    return ClipRRect(
      borderRadius: AppRadii.brLg,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
        child: Container(
          alignment: Alignment.center,
          color: Palette.overlayScrim,
          padding: const EdgeInsets.all(12),
          child: SingleChildScrollView(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < _compactWidth;

                return Container(
                  decoration: BoxDecoration(
                    color: Palette.navy2,
                    border: Border.all(color: Palette.lineStrong),
                    borderRadius: AppRadii.brXl,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  child: Column(
                    mainAxisSize: .min,
                    crossAxisAlignment: .start,
                    spacing: 12,
                    children: [
                      Row(
                        mainAxisSize: .min,
                        spacing: 9,
                        children: [
                          const Icon(Icons.bolt, size: 20, color: Palette.red),
                          Text(
                            l10n.title,
                            style: AppText.display.copyWith(fontSize: 19),
                          ),
                        ],
                      ),
                      _EscrowNote(stake: hasStake ? stake : null),
                      _Countdown(
                        gameId: _gameId,
                        deadline: deadline,
                        now: now.value,
                      ),
                      if (!isCompact)
                        Text(
                          _gameState.disconnectGrace == null
                              ? l10n.ruleNoGrace
                              : l10n.rule(
                                  grace: formatCountdown(
                                    _gameState.disconnectGrace!,
                                  ),
                                ),
                          style: AppText.caption.copyWith(
                            color: Palette.inkDim,
                            height: 1.5,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// "Your stake is safe in escrow" — the first thing a player wants to know when
/// the board goes dark.
class _EscrowNote extends StatelessWidget {
  const _EscrowNote({required this.stake});

  final Money? stake;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.connection.lost;
    final amount = stake;

    return Row(
      crossAxisAlignment: .start,
      spacing: 10,
      children: [
        const Icon(
          Icons.verified_user_outlined,
          size: 17,
          color: Palette.yellow,
        ),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                if (amount != null) ...[
                  TextSpan(text: l10n.escrowLead),
                  WidgetSpan(
                    alignment: .middle,
                    child: CoinAmount(
                      amount: formatMoneyNoTrailingZeroes(amount),
                      size: 13,
                    ),
                  ),
                  TextSpan(text: l10n.escrowTail),
                  TextSpan(
                    text: l10n.escrowNote,
                    style: AppText.caption.copyWith(color: Palette.inkDim),
                  ),
                ] else
                  TextSpan(
                    text: l10n.escrowCasual,
                    style: AppText.caption.copyWith(color: Palette.inkDim),
                  ),
              ],
            ),
            style: AppText.captionStrong.copyWith(height: 1.5),
          ),
        ),
      ],
    );
  }
}

/// The countdown dial plus what the app is doing to get back: which reconnect
/// attempt is running, when the next one fires, and a way to skip the wait.
class _Countdown extends ConsumerWidget {
  const _Countdown({
    required this.gameId,
    required this.deadline,
    required this.now,
  });

  final GameDeadline? deadline;
  final DateTime now;
  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.connection.lost;
    final connection = ref.watch(gameConnectionProvider(gameId));
    final at = deadline;
    final isSettling = at != null && at.remaining(now) == Duration.zero;

    return Row(
      crossAxisAlignment: .center,
      spacing: 18,
      children: [
        if (at != null)
          Column(
            mainAxisSize: .min,
            spacing: 4,
            children: [
              Ring(
                pct: at.fractionLeft(now),
                color: Palette.red,
                label: formatCountdown(at.remaining(now)),
                size: 82,
                stroke: 7,
              ),
              Text(
                at.isGraceWindow ? l10n.untilForfeit : l10n.untilFlagFalls,
                style: AppText.caption.copyWith(color: Palette.inkDim),
              ),
            ],
          ),
        Expanded(
          child: isSettling
              // At zero there is nothing left to reconnect to: the server is
              // already settling the game, and going on promising another
              // attempt is the one thing the card must not do.
              ? Text(
                  l10n.settling,
                  style: AppText.caption.copyWith(color: Palette.inkDim),
                )
              : Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  spacing: 10,
                  children: [
                    Row(
                      spacing: 9,
                      children: [
                        const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Palette.yellow,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            l10n.reconnecting(
                              attempt: connection.attemptAt(now),
                              seconds:
                                  (connection.nextRetryIn(now).inMilliseconds /
                                          1000)
                                      .ceil(),
                            ),
                            style: AppText.caption.copyWith(
                              color: Palette.inkDim,
                            ),
                          ),
                        ),
                      ],
                    ),
                    GhostButton(
                      onPressed: () => ref
                          .read(gameConnectionProvider(gameId).notifier)
                          .retryNow(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      child: Text(l10n.retryNow, style: AppText.captionStrong),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';

/// The viewer's own challenges still waiting for an answer (EG-800): who each
/// is to, for how much, at what time control, for how long it has waited, and
/// a Cancel that withdraws it.
///
/// Nothing at all when there is none — while the list loads, when it failed,
/// for a guest — so the lobby carries no empty heading for a thing most
/// players never do.
class OutgoingChallenges extends ConsumerWidget {
  const OutgoingChallenges({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenges =
        ref.watch(outgoingChallengesControllerProvider).value ?? const <Game>[];

    if (challenges.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(
            context.t.lobby.outgoing.title,
            style: AppText.captionStrong.copyWith(color: Palette.inkDim),
          ),
          const SizedBox(height: 6),
          for (final challenge in challenges)
            _OutgoingChallengeRow(challenge: challenge),
        ],
      ),
    );
  }
}

/// One challenge, with a clock of its own: the waiting time ticks while the
/// list around it stays still.
class _OutgoingChallengeRow extends HookConsumerWidget {
  const _OutgoingChallengeRow({required this._challenge});

  final Game _challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = useNow();
    final strings = context.t.lobby.outgoing;
    final nickname = _challenge.nicknameToChallenge ?? '—';
    final created = _challenge.createdAt ?? now;
    final wait = now.difference(created).inSeconds.clamp(0, 1 << 30);

    Future<void> cancel() async {
      final snack = AppSnack.of(context);

      try {
        await ref
            .read(outgoingChallengesControllerProvider.notifier)
            .cancel(_challenge);

        snack.confirm(strings.cancelled(nickname: nickname));
      } catch (_) {
        snack.error(strings.cancelError);
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          GameVariantIcon(
            variant: _challenge.variant,
            size: 16,
            color: _challenge.variant.color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  strings.to(nickname: nickname),
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: AppText.bodyStrong,
                ),
                FittedBox(
                  fit: .scaleDown,
                  alignment: .centerStart,
                  child: Row(
                    mainAxisSize: .min,
                    children: [
                      Text(
                        '${_challenge.variant.label(context)} '
                        '${tcOf(_challenge)} · ',
                        style: AppText.caption,
                      ),
                      Coin(size: 11),
                      Text(
                        ' ${_challenge.bet.format('0')} · '
                        '${strings.waiting(wait: fmtWait(wait))}',
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GhostButton(
            onPressed: cancel,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            child: Text(strings.cancel, style: AppText.captionStrong),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/blocks.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// The players the viewer has blocked, each with the way to undo it (EG-734).
///
/// A block is made on somebody's profile, which is the last place its author
/// goes back to once it has done its work — so the list of them lives here,
/// with the other answers to "who can reach me".
class BlockedPlayersCard extends ConsumerWidget {
  const BlockedPlayersCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.privacy.blocked;

    return SettingsCard(
      title: t.title,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: switch (ref.watch(blockedUsersProvider)) {
            AsyncData(value: final blocked) when blocked.isEmpty =>
              EmptyState.line(t.empty),
            AsyncData(value: final blocked) => Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              spacing: 10,
              children: [
                Text(
                  t.desc,
                  style: AppText.caption.copyWith(color: Palette.inkDim),
                ),
                for (final player in blocked) _BlockedRow(player: player),
              ],
            ),
            // A failed read is not an empty list: saying "nobody" here would
            // tell somebody their block was gone.
            AsyncError() => EmptyState.line(t.loadError),
            _ => const Center(
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          },
        ),
      ],
    );
  }
}

class _BlockedRow extends HookConsumerWidget {
  const _BlockedRow({required this._player});

  final BlockedUser _player;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBusy = useState(false);

    Future<void> unblock() async {
      final messenger = ScaffoldMessenger.of(context);
      final failed = context.t.user.profile.actions.actionFailed;

      isBusy.value = true;

      try {
        await ref.read(blockActionsProvider.notifier).unblock(_player.id);
      } on Object {
        messenger.showSnackBar(SnackBar(content: Text(failed)));
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return Row(
      spacing: 10,
      children: [
        UserAvatar(
          avatarUrl: _player.avatarUrl,
          nickname: _player.nickname,
          size: 30,
        ),
        Expanded(
          child: ProfileLink(
            nickname: _player.nickname,
            child: Text(
              _player.nickname,
              overflow: .ellipsis,
              style: AppText.bodyBold,
            ),
          ),
        ),
        GhostButton(
          onPressed: isBusy.value ? null : unblock,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(context.t.settings.privacy.blocked.unblock),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/integration/dispute_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';

/// How many of the games against a player the dialog offers — the most
/// recent, which is what a report is nearly always about.
const _offeredGames = 8;

/// Reports [nickname] to the Tribunal, through a game the two played.
///
/// A panel judges evidence, and a report that names a person and nothing else
/// gives it none. So the reporter picks the game it is about — from their own
/// history against this player — and says what happened; that files the same
/// complaint the result card's dispute does. With no game between the two the
/// dialog says what a report needs instead of taking one it could not use.
Future<void> showReportPlayerDialog(
  BuildContext context, {
  required String nickname,
}) => showDialog<void>(
  context: context,
  builder: (_) => _ReportPlayerDialog(nickname: nickname),
);

class _ReportPlayerDialog extends HookConsumerWidget {
  const _ReportPlayerDialog({required this._nickname});

  final String _nickname;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.report;
    final viewerId = ref.watch(currentUserProvider).value?.id;

    final history = viewerId == null
        ? const AsyncData(<ProfileGame>[])
        : ref.watch(profileGamesProvider(viewerId));

    // One row a game: a series is several rounds under one id, and the report
    // is filed against the game.
    final games = <String, ProfileGame>{
      for (final game in history.value ?? const <ProfileGame>[])
        if (game.opponentNickname == _nickname) game.id: game,
    }.values.take(_offeredGames).toList();

    final selectedId = useState<String?>(null);
    final reason = useTextEditingController();
    final isBusy = useState(false);

    useListenable(reason);

    final gameId = selectedId.value ?? games.firstOrNull?.id;
    final canSend = gameId != null && reason.text.trim().isNotEmpty;

    Future<void> send() async {
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);

      if (gameId == null || isBusy.value) return;

      isBusy.value = true;

      try {
        await fileGameReport(ref, gameId: gameId, reason: reason.text.trim());

        messenger.showSnackBar(SnackBar(content: Text(t.sent)));
        // The dialog owns this route, so this is the context to pop.
        navigator.pop();
      } on Object {
        messenger.showSnackBar(SnackBar(content: Text(t.failed)));
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return AlertDialog(
      backgroundColor: Palette.navy2,
      shape: RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      title: Text(t.title(nickname: _nickname), style: AppText.h3),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: switch (history) {
          AsyncLoading() => const SizedBox(
            height: 80,
            child: Center(
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          _ when games.isEmpty => Text(
            t.noGames(nickname: _nickname),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
          _ => SingleChildScrollView(
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              spacing: 12,
              children: [
                Text(
                  t.body,
                  style: AppText.caption.copyWith(color: Palette.inkDim),
                ),
                Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .stretch,
                  spacing: 6,
                  children: [
                    for (final game in games)
                      _GameChoice(
                        game: game,
                        isSelected: game.id == gameId,
                        onTap: () => selectedId.value = game.id,
                      ),
                  ],
                ),
                TextField(
                  controller: reason,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: InputDecoration(hintText: t.hint),
                ),
              ],
            ),
          ),
        },
      ),
      actions: [
        GhostButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.t.user.profile.actions.cancel),
        ),
        if (games.isNotEmpty)
          GoldButton(
            onPressed: canSend && !isBusy.value ? send : null,
            child: Text(t.send),
          ),
      ],
    );
  }
}

/// One game the report can be about: when it was played and how it ended for
/// the reporter.
class _GameChoice extends StatelessWidget {
  const _GameChoice({
    required this._game,
    required this._isSelected,
    required this._onTap,
  });

  final ProfileGame _game;
  final bool _isSelected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.report;

    final result = switch (_game.winnerSide) {
      null => t.resultDraw,
      final winner when winner == _game.side => t.resultWon,
      _ => t.resultLost,
    };

    return InkWell(
      onTap: _onTap,
      borderRadius: AppRadii.brMd,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _isSelected ? Palette.yellowFill08 : Palette.navy1,
          border: Border.all(
            color: _isSelected ? Palette.yellow : Palette.line,
          ),
          borderRadius: AppRadii.brMd,
        ),
        child: Row(
          spacing: 10,
          children: [
            Icon(
              _isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 16,
              color: _isSelected ? Palette.yellow : Palette.inkFaint,
            ),
            Expanded(
              child: Text(
                DateFormat.yMMMd(
                  appDateLocale,
                ).add_Hm().format(_game.playedAt.toLocal()),
                style: AppText.caption.copyWith(color: Palette.ink),
              ),
            ),
            Text(
              result,
              style: AppText.captionStrong.copyWith(color: Palette.inkDim),
            ),
          ],
        ),
      ),
    );
  }
}

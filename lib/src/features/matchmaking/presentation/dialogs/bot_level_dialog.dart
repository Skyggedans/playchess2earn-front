import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/bot_game_terms.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/bot_level.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/errors/bot_game_exception.dart';

/// Picks how strong the computer plays and starts the game (EG-883), on the
/// time control and side of the search in [criteria].
///
/// Completes with what came of it — the game to open, or the sentence to say
/// why there is none — or null when the player closed the picker. The page
/// acts on it once the dialog is gone, so a message lands on the page rather
/// than under the dialog's scrim.
Future<BotGamePick?> showBotLevelDialog(
  BuildContext context, {
  required MatchmakingCriteria criteria,
}) => showDialog<BotGamePick>(
  context: context,
  barrierColor: Palette.overlayScrim,
  builder: (_) => BotLevelDialog(criteria: criteria),
);

/// What the level picker came to.
sealed class BotGamePick {
  const BotGamePick();
}

/// A game to open: the one just started, or — [isExisting] — the one the
/// player already had running against the computer.
class BotGameOpened extends BotGamePick {
  const BotGameOpened(this.gameId, {this.isExisting = false});

  final String gameId;
  final bool isExisting;
}

/// No game: [message] says why.
class BotGameRefused extends BotGamePick {
  const BotGameRefused(this.message);

  final String message;
}

class BotLevelDialog extends HookConsumerWidget {
  const BotLevelDialog({super.key, required this._criteria});

  final MatchmakingCriteria _criteria;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.matchmaking;
    final pending = useState<BotLevel?>(null);
    final isBusy = pending.value != null;

    // What the request for [level] came to, every failure included: the
    // dialog closes on all of them, and the page says why.
    Future<BotGamePick> start(BotLevel level) async {
      try {
        final gameId = await ref
            .read(matchmakingControllerProvider.notifier)
            .playComputer(_criteria.botGameTerms(level));

        return BotGameOpened(gameId);
      } on BotGameActiveException catch (error) {
        return switch (error.gameId) {
          final gameId? => BotGameOpened(gameId, isExisting: true),
          null => BotGameRefused(l10n.errors.botActiveNoGame),
        };
      } on BotVariantUnsupportedException {
        return BotGameRefused(l10n.errors.botUnsupported);
      } catch (_) {
        return BotGameRefused(l10n.errors.botFailed);
      }
    }

    // Popped through this dialog's own navigator, so the dialog closes and
    // not the page under it.
    Future<void> pick(BotLevel level) async {
      if (pending.value != null) return;

      pending.value = level;

      final navigator = Navigator.of(context);
      final result = await start(level);

      if (context.mounted) navigator.pop(result);
    }

    return PopScope(
      canPop: !isBusy,
      child: Dialog(
        key: E2eKeys.botLevelDialog,
        backgroundColor: Palette.navy1,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.smart_toy_rounded,
                      size: 20,
                      color: Palette.yellow,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(l10n.botLevel.title, style: AppText.h2),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(l10n.botLevel.subtitle, style: AppText.bodyDim),
                const SizedBox(height: 18),
                ...BotLevel.values.map(
                  (level) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _LevelOption(
                      level: level,
                      isPending: pending.value == level,
                      isEnabled: !isBusy,
                      onTap: () => pick(level),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: GhostButton(
                    onPressed: isBusy
                        ? null
                        : () => Navigator.of(context).pop(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Text(l10n.botLevel.cancel),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One level: its name and rough rating, a line on how it plays, and a
/// spinner while the game it asked for is being started.
class _LevelOption extends StatelessWidget {
  const _LevelOption({
    required this._level,
    required this._isPending,
    required this._isEnabled,
    required this._onTap,
  });

  final BotLevel _level;
  final bool _isPending;
  final bool _isEnabled;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.matchmaking.botLevel;
    final (name, hint) = switch (_level) {
      .easy => (l10n.easy, l10n.easyHint),
      .medium => (l10n.medium, l10n.mediumHint),
      .hard => (l10n.hard, l10n.hardHint),
    };

    return Material(
      key: E2eKeys.botLevel(_level.name),
      color: _isPending ? Palette.yellowFill12 : Palette.navy3,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.brMd,
        side: BorderSide(color: _isPending ? Palette.yellow : Palette.line),
      ),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: _isEnabled ? _onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: .min,
                    crossAxisAlignment: .start,
                    spacing: 2,
                    children: [
                      Row(
                        spacing: 8,
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              overflow: .ellipsis,
                              style: AppText.bodyBold,
                            ),
                          ),
                          Text(
                            l10n.rating(rating: _level.rating),
                            style: AppText.statusLabel,
                          ),
                        ],
                      ),
                      Text(
                        hint,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: AppText.captionFaint,
                      ),
                    ],
                  ),
                ),
                if (_isPending)
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: Palette.inkDim,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

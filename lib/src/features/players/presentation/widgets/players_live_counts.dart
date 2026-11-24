import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/green_dot.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// "29 players · ● 2 online · 3 games playing · 1 in lobby" (EG-802).
///
/// The players header draws it with the total; the lobby card draws it
/// without, under its title. "N online" is the way into the Online filter,
/// whose list that number counts exactly: on the players page it turns the
/// filter on in place, and from the lobby ([_isLinkingToBoard]) it opens the
/// board with only that filter on.
///
/// A [Wrap] of whole items rather than one line: at a phone's width the line
/// runs out before the counts do, and an item that moves down whole reads
/// better than one cut to an ellipsis. Each item is its own pill, with no "·"
/// between them: a separator that travels with its item opened the wrapped
/// line with "· 0 in lobby" (EG-826). A count the server does not send yet is
/// left out, and so is the whole strip until the first answer.
///
/// A guest is not shown a zero online count. The server counts only the
/// players whose presence the viewer may see, and most show it to friends
/// alone, so a signed-out visitor's zero says nothing about who is here.
class PlayersLiveCounts extends ConsumerWidget {
  const PlayersLiveCounts({
    super.key,
    this._isShowingTotal = false,
    this._isLinkingToBoard = false,
  });

  final bool _isShowingTotal;
  final bool _isLinkingToBoard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(playersStatsProvider).value;
    final isGuest = ref.watch(currentUserProvider).value == null;

    if (stats == null) return const SizedBox.shrink();

    final hero = context.t.players.hero;
    final formatter = appDecimal();
    final gamesPlaying = stats.gamesPlaying;
    final lobbyOpen = stats.lobbyOpen;

    return Wrap(
      crossAxisAlignment: .center,
      spacing: 6,
      runSpacing: 6,
      children: [
        if (_isShowingTotal)
          _Count(
            text: hero.players(
              n: stats.total,
              count: formatter.format(stats.total),
            ),
          ),
        if (!isGuest || stats.online > 0)
          _OnlineCount(
            text: hero.online(count: formatter.format(stats.online)),
            tooltip: hero.showOnline,
            onTap: () => _showOnline(context, ref),
          ),
        if (gamesPlaying != null)
          _Count(
            text: hero.playing(
              n: gamesPlaying,
              count: formatter.format(gamesPlaying),
            ),
          ),
        if (lobbyOpen != null)
          _Count(text: hero.inLobby(count: formatter.format(lobbyOpen))),
      ],
    );
  }

  void _showOnline(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(playersFilterSelectionProvider.notifier);

    if (!_isLinkingToBoard) {
      notifier.update(
        ref.read(playersFilterSelectionProvider).copyWith(status: .online),
      );

      return;
    }

    // From outside the board a filter left over from an earlier visit would
    // list fewer people than the number just tapped; start from Online alone.
    notifier
      ..reset()
      ..update(const PlayerFilter(status: .online));

    const PlayersRoute().go(context);
  }
}

/// One item of the strip: a pill sized to its text, which wraps whole.
class _Pill extends StatelessWidget {
  const _Pill({required this._child});

  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        border: Border.all(color: Palette.line),
      ),
      child: _child,
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this._text});

  final String _text;

  @override
  Widget build(BuildContext context) {
    return _Pill(
      child: Text(
        _text,
        maxLines: 1,
        overflow: .ellipsis,
        style: AppText.caption.copyWith(color: Palette.inkDim),
      ),
    );
  }
}

class _OnlineCount extends StatelessWidget {
  const _OnlineCount({
    required this._text,
    required this._tooltip,
    required this._onTap,
  });

  final String _text;
  final String _tooltip;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: _tooltip,
      child: Semantics(
        button: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: .opaque,
            onTap: _onTap,
            child: _Pill(
              child: Row(
                mainAxisSize: .min,
                children: [
                  const GreenDot(),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      _text,
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: AppText.captionStrong.copyWith(
                        color: Palette.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

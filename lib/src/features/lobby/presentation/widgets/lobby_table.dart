import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_empty_state.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// The dense, wide-layout lobby table: a header row followed by one row per
/// game. [boostPanel], when given, is inserted just under the viewer's own row;
/// [onClearFilter] shapes the empty state (see [LobbyEmptyState]).
class LobbyTable extends StatelessWidget {
  const LobbyTable({
    super.key,
    required this._rows,
    required this._onJoin,
    required this._onClearFilter,
    this._boostPanel,
  });

  final List<LobbyRow> _rows;
  final ValueChanged<String> _onJoin;
  final VoidCallback? _onClearFilter;
  final Widget? _boostPanel;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        const _TableHeader(),
        if (_rows.isEmpty)
          LobbyEmptyState(onClearFilter: _onClearFilter)
        else
          ..._rows.expand(
            (game) => [
              _TableRow(game: game, onJoin: _onJoin),
              if (game.mine && _boostPanel != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _boostPanel,
                ),
            ],
          ),
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 28),
          _HeaderCell(label: l10n.lobby.board.colPlayer, flex: 30),
          _HeaderCell(label: l10n.lobby.board.colReputation, flex: 16),
          _HeaderCell(label: l10n.lobby.board.colMode, flex: 22),
          _HeaderCell(label: l10n.lobby.board.colAwaiting, flex: 16),
          _HeaderCell(label: l10n.lobby.board.colStake, flex: 12),
          _HeaderCell(label: l10n.lobby.board.colVideo, flex: 12),
          _HeaderCell(
            label: l10n.lobby.board.colAction,
            flex: 18,
            align: TextAlign.right,
          ),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell({
    required this._label,
    required this._flex,
    this._align = TextAlign.start,
  });

  final String _label;
  final int _flex;
  final TextAlign _align;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: _flex,
      child: Text(
        _label.toUpperCase(),
        textAlign: _align,
        style: AppText.label.copyWith(
          letterSpacing: .5,
          color: Palette.inkFaint,
        ),
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({required this._game, required this._onJoin});

  final LobbyRow _game;
  final ValueChanged<String> _onJoin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        gradient: _game.mine
            ? const LinearGradient(
                colors: [Palette.yellowFill12, Colors.transparent],
                stops: [0, .7],
              )
            : null,
        border: Border(
          bottom: const BorderSide(color: Palette.line),
          left: _game.mine
              ? const BorderSide(color: Palette.yellow, width: 3)
              : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '${_game.position}',
              style: AppText.display.copyWith(
                fontSize: 17,
                color: _game.mine ? Palette.yellow : Palette.inkDim,
              ),
            ),
          ),
          Expanded(flex: 30, child: _PlayerCell(game: _game)),
          Expanded(
            flex: 16,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: ReputationPill(reputation: _game.reputation),
            ),
          ),
          Expanded(
            flex: 22,
            child: ModeCell(mode: _game.mode, tc: _game.tc),
          ),
          Expanded(
            flex: 16,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: WaitCell(wait: _game.wait),
            ),
          ),
          Expanded(
            flex: 12,
            child: CoinAmount(
              amount: _game.stake,
              size: 13,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(
            flex: 12,
            child: Align(
              alignment: Alignment.centerLeft,
              child: VideoCell(rec: _game.rec),
            ),
          ),
          Expanded(
            flex: 18,
            child: Align(
              alignment: Alignment.centerRight,
              child: _game.mine
                  ? const SizedBox.shrink()
                  : JoinButton(onTap: () => _onJoin(_game.id)),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerCell extends StatelessWidget {
  const _PlayerCell({required this._game});

  final LobbyRow _game;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PlayerAvatar(name: _game.name, isOnline: _game.isOnline),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Row(
                mainAxisSize: .min,
                children: [
                  Flexible(
                    child: ProfileLink(
                      nickname: _game.name,
                      child: Text(
                        _game.name,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong,
                      ),
                    ),
                  ),
                  if (_game.mine) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: const BoxDecoration(
                        color: Palette.yellow,
                        borderRadius: BorderRadius.all(Radius.circular(5)),
                      ),
                      child: Text('YOU', style: AppText.badge),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Pill(child: Text('${_game.rating}')),
                ],
              ),
              Text(
                _game.isOnline
                    ? context.t.lobby.board.online
                    : context.t.lobby.board.offline,
                style: AppText.statusLabel.copyWith(
                  color: _game.isOnline ? Palette.green : Palette.inkFaint,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

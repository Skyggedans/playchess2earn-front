import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';

/// The dense, wide-layout lobby table: a header row followed by one row per
/// game. [boostPanel], when given, is inserted just under the viewer's own row.
class LobbyTable extends StatelessWidget {
  const LobbyTable({
    super.key,
    required this.rows,
    required this.onJoin,
    this.boostPanel,
  });

  final List<LobbyRow> rows;
  final ValueChanged<String> onJoin;
  final Widget? boostPanel;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        const _TableHeader(),
        for (var i = 0; i < rows.length; i++) ...[
          _TableRow(game: rows[i], rank: i + 1, onJoin: onJoin),
          if (rows[i].mine && boostPanel != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: boostPanel,
            ),
        ],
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
          _HeaderCell(label: l10n.lobby.board.colFairPlay, flex: 16),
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
    required this.label,
    required this.flex,
    this.align = TextAlign.start,
  });

  final String label;
  final int flex;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        label.toUpperCase(),
        textAlign: align,
        style: AppText.label.copyWith(
          letterSpacing: .5,
          color: Palette.inkFaint,
        ),
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.game,
    required this.rank,
    required this.onJoin,
  });

  final LobbyRow game;
  final int rank;
  final ValueChanged<String> onJoin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        gradient: game.mine
            ? const LinearGradient(
                colors: [Palette.yellowFill12, Colors.transparent],
                stops: [0, .7],
              )
            : null,
        border: Border(
          bottom: const BorderSide(color: Palette.line),
          left: game.mine
              ? const BorderSide(color: Palette.yellow, width: 3)
              : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$rank',
              style: AppText.display.copyWith(
                fontSize: 17,
                color: game.mine ? Palette.yellow : Palette.inkDim,
              ),
            ),
          ),
          Expanded(flex: 30, child: _PlayerCell(game: game)),
          Expanded(
            flex: 16,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: FairPill(fair: game.fair, flags: game.flags),
            ),
          ),
          Expanded(
            flex: 22,
            child: ModeCell(mode: game.mode, tc: game.tc),
          ),
          Expanded(
            flex: 16,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: WaitCell(wait: game.wait),
            ),
          ),
          Expanded(
            flex: 12,
            child: CoinAmount(
              amount: game.stake,
              size: 13,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(
            flex: 12,
            child: Align(
              alignment: Alignment.centerLeft,
              child: VideoCell(rec: game.rec),
            ),
          ),
          Expanded(
            flex: 18,
            child: Align(
              alignment: Alignment.centerRight,
              child: game.mine
                  ? const SizedBox.shrink()
                  : JoinButton(onTap: () => onJoin(game.id)),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerCell extends StatelessWidget {
  const _PlayerCell({required this.game});

  final LobbyRow game;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PlayerAvatar(name: game.name, online: game.online),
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
                    child: Text(
                      game.name,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyStrong,
                    ),
                  ),
                  if (game.mine) ...[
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
                  Pill(child: Text('${game.rating}')),
                ],
              ),
              Text(
                game.online
                    ? context.t.lobby.board.online
                    : context.t.lobby.board.offline,
                style: AppText.statusLabel.copyWith(
                  color: game.online ? Palette.green : Palette.inkFaint,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

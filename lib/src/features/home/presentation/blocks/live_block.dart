import 'package:flutter/material.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/home/presentation/widgets/fen_board.dart';

typedef _Player = ({String name, int rating});
typedef _Clock = ({String time, bool danger});
typedef _Live = ({
  GameVariant mode,
  int stake,
  _Player top,
  _Player bot,
  _Clock tc,
  _Clock bc,
  int bets,
  int betW,
  int betB,
  String fen,
});

const _modeDot = {
  GameVariant.classic: Palette.yellow,
  GameVariant.crazyHouse: Palette.blue,
  GameVariant.chess960: Palette.blue,
  GameVariant.kingOfTheHill: Palette.green,
  GameVariant.atomic: Palette.red,
};

const _live = <_Live>[
  (
    mode: .crazyHouse,
    stake: 10,
    top: (name: 'rookie22', rating: 1180),
    bot: (name: 'knightmare', rating: 1402),
    tc: (time: '1:59', danger: true),
    bc: (time: '2:30', danger: false),
    bets: 5,
    betW: 4,
    betB: 1,
    fen: '3q1rk1/pp3ppp/2n1bn2/2bpp3/4P3/2NP1N2/PPPBQPPP/R3K2R',
  ),
  (
    mode: .classic,
    stake: 50,
    top: (name: 'maria_k', rating: 1633),
    bot: (name: 'ivanov', rating: 1571),
    tc: (time: '3:12', danger: false),
    bc: (time: '0:48', danger: true),
    bets: 12,
    betW: 7,
    betB: 5,
    fen: 'r1bq1rk1/pppp1ppp/2n2n2/2b1p3/2B1P3/3P1N2/PPP2PPP/RNBQ1RK1',
  ),
  (
    mode: .chess960,
    stake: 100,
    top: (name: 'tal_fan', rating: 1899),
    bot: (name: 'petrosian', rating: 1845),
    tc: (time: '8:04', danger: false),
    bc: (time: '7:21', danger: false),
    bets: 28,
    betW: 16,
    betB: 12,
    fen: '3qr1k1/1b3ppp/p2p1n2/1p2p3/4P3/2N2Q1P/PPP2PP1/2KR1B1R',
  ),
  (
    mode: .classic,
    stake: 10,
    top: (name: 'bishopric', rating: 1290),
    bot: (name: 'rookie22', rating: 1180),
    tc: (time: '0:22', danger: true),
    bc: (time: '1:03', danger: false),
    bets: 3,
    betW: 1,
    betB: 2,
    fen: 'r3k2r/pppb1ppp/2n2n2/3pp3/3PP3/2NB1N2/PPP2PPP/R3K2R',
  ),
  (
    mode: .kingOfTheHill,
    stake: 20,
    top: (name: 'ivanov', rating: 1571),
    bot: (name: 'tal_fan', rating: 1899),
    tc: (time: '4:40', danger: false),
    bc: (time: '5:11', danger: false),
    bets: 9,
    betW: 6,
    betB: 3,
    fen: '2r2rk1/pp1bqppp/2n1pn2/3p4/3P1B2/2NBPN2/PPQ2PPP/2R2RK1',
  ),
  (
    mode: .atomic,
    stake: 15,
    top: (name: 'knightmare', rating: 1402),
    bot: (name: 'maria_k', rating: 1633),
    tc: (time: '2:08', danger: false),
    bc: (time: '1:57', danger: false),
    bets: 7,
    betW: 2,
    betB: 5,
    fen: 'r2q1rk1/1b2bppp/p1n1pn2/1p6/3P4/1BN1PN2/PP3PPP/R1BQ1RK1',
  ),
];

/// Mode filter chips; `null` is the leading "all" chip.
const _filters = <GameVariant?>[
  null,
  GameVariant.classic,
  GameVariant.crazyHouse,
  GameVariant.chess960,
  GameVariant.kingOfTheHill,
  GameVariant.atomic,
];

/// `.live-sec` — "Live now" spectate grid with a mode filter.
class LiveBlock extends StatefulWidget {
  const LiveBlock({super.key});

  @override
  State<LiveBlock> createState() => _LiveSectionState();
}

class _LiveSectionState extends State<LiveBlock> {
  GameVariant? _filter;

  @override
  Widget build(BuildContext context) {
    final shown = _filter == null
        ? _live
        : _live.where((g) => g.mode == _filter).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              const _LiveDot(),
              const SizedBox(width: 12),
              Text(context.t.home.live.heading, style: AppText.h3),
              const SizedBox(width: 12),
              const Flexible(
                child: Text(
                  '1,284 money games in progress',
                  style: TextStyle(fontSize: 13, color: Palette.inkDim),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final f in _filters)
                AppFilterChip(
                  label: f == null
                      ? context.t.lobby.board.filterAll
                      : f.label(context),
                  selected: _filter == f,
                  onTap: () => setState(() => _filter = f),
                ),
            ],
          ),
          const SizedBox(height: 16),
          AdaptiveColumns(
            minItemWidth: 300,
            maxColumns: 3,
            spacing: 16,
            runSpacing: 16,
            children: [for (final g in shown) _LiveCard(game: g)],
          ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Palette.green,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x2E38CC5D), blurRadius: 0, spreadRadius: 4),
        ],
      ),
    );
  }
}

class _LiveCard extends StatelessWidget {
  const _LiveCard({required this.game});

  final _Live game;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      radius: const BorderRadius.all(Radius.circular(16)),
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              GlyphBadge(
                icon: Icons.grid_view_rounded,
                boxSize: 26,
                iconSize: 16,
                foreground: _modeDot[game.mode] ?? Palette.yellow,
                radius: const BorderRadius.all(Radius.circular(8)),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  game.mode.label(context),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Palette.ink,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              CoinAmount(
                amount: '${game.stake}',
                size: 13,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                '${context.t.home.live.watch} →',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Palette.yellow,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          _PlayerLine(player: game.top, side: 'black', clock: game.tc),
          const SizedBox(height: 4),
          AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder: (context, c) =>
                  FenBoard(fen: game.fen, size: c.maxWidth),
            ),
          ),
          const SizedBox(height: 4),
          _PlayerLine(player: game.bot, side: 'white', clock: game.bc),
          const SizedBox(height: 11),
          const Divider(height: 1, color: Palette.line),
          const SizedBox(height: 11),
          Row(
            children: [
              Icon(Icons.person_outline, size: 13, color: Palette.inkDim),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  context.t.home.live.placedBets(count: game.bets),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Palette.inkDim,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _BetPill(side: 'white', count: game.betW),
              const SizedBox(width: 6),
              _BetPill(side: 'black', count: game.betB),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Coin(size: 14),
              const SizedBox(width: 6),
              Text(
                '${context.t.home.live.win} ',
                style: const TextStyle(fontSize: 13, color: Palette.inkDim),
              ),
              Text(
                '${game.stake * 2}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Palette.yellow,
                ),
              ),
              const Spacer(),
              GoldButton(
                onPressed: () {},
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: .min,
                  children: [
                    Icon(Icons.bolt, size: 13),
                    const SizedBox(width: 6),
                    Text(context.t.home.live.placeBet),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlayerLine extends StatelessWidget {
  const _PlayerLine({
    required this.player,
    required this.side,
    required this.clock,
  });

  final _Player player;
  final String side;
  final _Clock clock;

  @override
  Widget build(BuildContext context) {
    final danger = clock.danger;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: side == 'white'
                  ? const Color(0xFFF3ECDD)
                  : const Color(0xFF14183A),
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              border: Border.all(color: const Color(0x4DF8EFE9)),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              player.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Palette.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: const BoxDecoration(
              color: Palette.navy3,
              borderRadius: BorderRadius.all(Radius.circular(6)),
            ),
            child: Text(
              '${player.rating}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Palette.inkDim,
              ),
            ),
          ),
          const Spacer(),
          Icon(
            Icons.schedule,
            size: 12,
            color: danger ? const Color(0xFFFF8D77) : Palette.inkDim,
          ),
          const SizedBox(width: 5),
          Text(
            clock.time,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: danger ? const Color(0xFFFF8D77) : Palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _BetPill extends StatelessWidget {
  const _BetPill({required this.side, required this.count});

  final String side;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: const BoxDecoration(
        color: Palette.navy3,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: side == 'white'
                  ? const Color(0xFFF3ECDD)
                  : const Color(0xFF14183A),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x4DF8EFE9)),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

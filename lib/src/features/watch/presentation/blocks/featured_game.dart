import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/watch/presentation/blocks/featured_chat.dart';

String _fmtClock(Duration d) {
  final minutes = d.inMinutes;
  final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');

  return '$minutes:$seconds';
}

/// The Watch hub's hero board: the biggest live money game on the board right
/// now, shown board-first with a prize-pool panel and a spectate CTA. Tapping
/// opens the game as a spectator.
class FeaturedGame extends StatelessWidget {
  const FeaturedGame({
    super.key,
    required this._state,
    this._accent = Palette.yellow,
  });

  final GameState _state;
  final Color _accent;

  @override
  Widget build(BuildContext context) {
    final id = _state.id!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.isNarrowerThan(Breakpoints.tablet);

        final board = _BoardColumn(state: _state, accent: _accent);

        final side = _SidePanel(
          state: _state,
          accent: _accent,
          onWatch: () => context.go('/$id'),
        );

        return SurfaceCard(
          padding: const EdgeInsets.all(16),
          child: isStacked
              ? Column(
                  crossAxisAlignment: .stretch,
                  children: [board, const SizedBox(height: 18), side],
                )
              : Row(
                  crossAxisAlignment: .start,
                  children: [
                    Expanded(flex: 5, child: board),
                    const SizedBox(width: 22),
                    Expanded(flex: 4, child: side),
                  ],
                ),
        );
      },
    );
  }
}

class _BoardColumn extends StatelessWidget {
  const _BoardColumn({required this.state, required this.accent});

  final GameState state;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final lobby = state.lobbyGame;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _FeaturedFlag(label: context.t.watch.featured.flag, accent: accent),
        const SizedBox(height: 12),
        _PlayerLine(
          name: state.blackPlayerNickname ?? '—',
          title: lobby?.blackPlayer?.title,
          rating: lobby?.blackPlayer?.rating,
          isBot: state.isBotAt(.black),
          time: state.blackPlayerTime,
          white: false,
          toMove: state.currentSide == .black,
        ),
        const SizedBox(height: 6),
        BoardWithHands(
          fen: state.fen,
          bottom: state.ownSide ?? .white,
          board: AspectRatio(
            aspectRatio: 1,
            child: RawBoard(gameState: state, isPreview: true),
          ),
        ),
        const SizedBox(height: 6),
        _PlayerLine(
          name: state.whitePlayerNickname ?? '—',
          title: lobby?.whitePlayer?.title,
          rating: lobby?.whitePlayer?.rating,
          isBot: state.isBotAt(.white),
          time: state.whitePlayerTime,
          white: true,
          toMove: state.currentSide == .white,
        ),
      ],
    );
  }
}

class _SidePanel extends StatelessWidget {
  const _SidePanel({
    required this.state,
    required this.accent,
    required this.onWatch,
  });

  final GameState state;
  final Color accent;
  final VoidCallback onWatch;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.featured;
    final lobby = state.lobbyGame;
    final variant = lobby?.variant;
    final stake = lobby == null ? 0 : moneyToDouble(lobby.bet).round();

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 8,
          crossAxisAlignment: .center,
          children: [
            Text(
              '${variant?.label(context) ?? ''} · ${t.move(count: state.fullMoves)}',
              style: AppText.captionStrong,
            ),
            CoinAmount(
              amount: t.stake(amount: stake),
              size: 13,
              style: AppText.captionStrong,
            ),
            if (state.viewers case final viewers?)
              Row(
                mainAxisSize: .min,
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 13,
                    color: Palette.inkFaint,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    t.viewers(count: formatCompactCount(viewers)),
                    style: AppText.captionStrong.copyWith(
                      color: Palette.inkDim,
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 16),
        _PrizePool(
          prize: stake * 2,
          label: t.prizeLabel,
          note: t.prizeNote,
          accent: accent,
        ),
        const SizedBox(height: 18),
        FeaturedChat(gameId: state.id!),
        const SizedBox(height: 18),
        GoldButton(
          expand: true,
          onPressed: onWatch,
          child: Row(
            mainAxisSize: .min,
            mainAxisAlignment: .center,
            children: [
              const Icon(Icons.videocam_outlined, size: 15),
              const SizedBox(width: 8),
              Text(t.watch),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrizePool extends StatelessWidget {
  const _PrizePool({
    required this._prize,
    required this._label,
    required this._note,
    required this._accent,
  });

  final int _prize;
  final String _label;
  final String _note;
  final Color _accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_accent.withValues(alpha: 0.12), Palette.navy2],
        ),
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(_label.toUpperCase(), style: AppText.label),
          const SizedBox(height: 8),
          Row(
            children: [
              const Coin(size: 20),
              const SizedBox(width: 8),
              Text(
                '$_prize',
                style: AppText.display.copyWith(fontSize: 30, color: _accent),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(_note, style: AppText.captionFaint),
        ],
      ),
    );
  }
}

class _FeaturedFlag extends StatelessWidget {
  const _FeaturedFlag({required this._label, required this._accent});

  final String _label;
  final Color _accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: Palette.green,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _label.toUpperCase(),
          style: AppText.label.copyWith(color: _accent),
        ),
      ],
    );
  }
}

class _PlayerLine extends StatelessWidget {
  const _PlayerLine({
    required this._name,
    required this._title,
    required this._rating,
    required this._isBot,
    required this._time,
    required this._white,
    required this._toMove,
  });

  final String _name;

  /// GM/IM/FM/CM, or null below that — the badge the grid card carries.
  final String? _title;
  final int? _rating;

  /// Whether this seat is the computer, which carries the BOT chip (EG-883).
  final bool _isBot;
  final Duration _time;
  final bool _white;
  final bool _toMove;

  @override
  Widget build(BuildContext context) {
    final isDanger = _toMove && _time < const Duration(minutes: 1);

    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: _white ? Palette.pieceWhite : Palette.pieceBlack,
            borderRadius: const BorderRadius.all(Radius.circular(4)),
            border: Border.all(color: const Color(0x4DF8EFE9)),
          ),
        ),
        const SizedBox(width: 8),
        if (_title case final title?) ...[
          TitleBadge(title),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            _name,
            overflow: TextOverflow.ellipsis,
            style: AppText.bodyStrong,
          ),
        ),
        if (_isBot) ...[const SizedBox(width: 6), const BotBadge()],
        if (_rating != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: const BoxDecoration(
              color: Palette.navy3,
              borderRadius: BorderRadius.all(Radius.circular(6)),
            ),
            child: Text('$_rating', style: AppText.statusLabel),
          ),
        ],
        const Spacer(),
        Icon(
          Icons.schedule,
          size: 12,
          color: isDanger ? Palette.redSoft : Palette.inkDim,
        ),
        const SizedBox(width: 5),
        Text(
          _fmtClock(_time),
          style: AppText.bodyStrong.copyWith(
            color: isDanger ? Palette.redSoft : Palette.ink,
          ),
        ),
      ],
    );
  }
}

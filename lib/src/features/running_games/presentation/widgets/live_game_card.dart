import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/enums/live_card_density.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// A clock under this threshold is highlighted as running out.
const _dangerTime = Duration(minutes: 1);

String _fmtClock(Duration d) {
  final minutes = d.inMinutes;
  final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');

  return '$minutes:$seconds';
}

/// One live game preview: the snapshot state, kept realtime by the game's own
/// public topic while the card is visible. Tapping opens the game as a
/// spectator.
///
/// Two densities, one card — see [LiveCardDensity]. The default is the home
/// feed's, so a host that says nothing gets exactly what it had.
class LiveGameCard extends ConsumerWidget {
  const LiveGameCard({
    super.key,
    required this._snapshot,
    this._density = .feed,
    this._accent = Palette.yellow,
  });

  final GameState _snapshot;
  final LiveCardDensity _density;

  /// What the card picks out with. Only the Watch hub passes anything else —
  /// see its layout controls.
  final Color _accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = _snapshot.id!;
    final state = ref.watch(liveGameStateProvider(id)).value ?? _snapshot;
    final lobby = state.lobbyGame ?? _snapshot.lobbyGame;
    final variant = lobby?.variant;
    final stake = lobby == null ? 0 : moneyToDouble(lobby.bet).round();

    final isDense = _density == .grid;
    final gap = isDense ? 8.0 : 11.0;

    return GestureDetector(
      onTap: () => context.go('/$id'),
      child: SurfaceCard(
        radius: const BorderRadius.all(Radius.circular(16)),
        padding: EdgeInsets.all(isDense ? 11 : 14),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            _CardHead(
              variant: variant,
              stake: stake,
              // The per-game topic carries no headcount — only the hub's
              // snapshot does — so fall back to it the way the lobby does,
              // rather than dropping the count the moment a move lands.
              viewers: state.viewers ?? _snapshot.viewers,
              isDense: isDense,
              accent: _accent,
            ),
            SizedBox(height: gap),
            _PlayerRow(
              name: state.blackPlayerNickname ?? '—',
              title: lobby?.blackPlayer?.title,
              rating: lobby?.blackPlayer?.rating,
              reputation: lobby?.blackPlayer?.reputation,
              // The per-game topic carries the seats, the snapshot the flags.
              isBot: state.isBotAt(.black) || _snapshot.isBotAt(.black),
              time: state.blackPlayerTime,
              isWhite: false,
              isToMove: state.currentSide == .black,
              isDense: isDense,
            ),
            const SizedBox(height: 4),
            BoardWithHands(
              fen: state.fen,
              bottom: state.ownSide ?? .white,
              board: AspectRatio(
                aspectRatio: 1,
                child: RawBoard(gameState: state, isPreview: true),
              ),
            ),
            const SizedBox(height: 4),
            _PlayerRow(
              name: state.whitePlayerNickname ?? '—',
              title: lobby?.whitePlayer?.title,
              rating: lobby?.whitePlayer?.rating,
              reputation: lobby?.whitePlayer?.reputation,
              isBot: state.isBotAt(.white) || _snapshot.isBotAt(.white),
              time: state.whitePlayerTime,
              isWhite: true,
              isToMove: state.currentSide == .white,
              isDense: isDense,
            ),
            SizedBox(height: gap),
            const Divider(height: 1, color: Palette.line),
            SizedBox(height: gap),
            _CardFoot(
              gameId: id,
              stake: stake,
              isDense: isDense,
              accent: _accent,
            ),
          ],
        ),
      ),
    );
  }
}

/// `lc-head` — the variant glyph, its label and the stake.
class _CardHead extends StatelessWidget {
  const _CardHead({
    required this._variant,
    required this._stake,
    required this._viewers,
    required this._isDense,
    required this._accent,
  });

  final GameVariant? _variant;
  final int _stake;

  /// Null when the frame did not carry a headcount — only the hub's snapshot
  /// does, so the feed card keeps its "Live →" marker instead.
  final int? _viewers;
  final bool _isDense;
  final Color _accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GlyphBadge(
          glyph: _variant == null
              ? null
              : GameVariantIcon(
                  variant: _variant,
                  size: _isDense ? 14 : 16,
                  color: _variant.color,
                ),
          icon: Icons.grid_view_rounded,
          boxSize: _isDense ? 22 : 26,
          iconSize: _isDense ? 14 : 16,
          foreground: _accent,
          radius: const BorderRadius.all(Radius.circular(8)),
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            _variant?.label(context) ?? '',
            overflow: TextOverflow.ellipsis,
            style: AppText.bodyStrong,
          ),
        ),
        const SizedBox(width: 9),
        CoinAmount(amount: '$_stake', size: 13, style: AppText.bodyStrong),
        const Spacer(),
        if (_isDense && _viewers != null) ...[
          const Icon(Icons.person_outline, size: 12, color: Palette.inkFaint),
          const SizedBox(width: 5),
          Text(
            formatCompactCount(_viewers),
            style: AppText.captionStrong.copyWith(color: Palette.inkDim),
          ),
        ] else
          Text(
            '${context.t.home.live.liveBadge} →',
            style: AppText.captionStrong.copyWith(color: _accent),
          ),
      ],
    );
  }
}

/// `lc-foot` — what the board is playing for, and the way in.
///
/// The feed spells the prize out ("Win 200"); the grid, which has three of
/// these to a row, says the same thing in the mockup's shorter "200 pool".
class _CardFoot extends StatelessWidget {
  const _CardFoot({
    required this._gameId,
    required this._stake,
    required this._isDense,
    required this._accent,
  });

  final String _gameId;
  final int _stake;
  final bool _isDense;
  final Color _accent;

  @override
  Widget build(BuildContext context) {
    final t = context.t.home.live;

    return Row(
      children: [
        Coin(size: _isDense ? 12 : 14),
        const SizedBox(width: 6),
        if (!_isDense) Text('${t.win} ', style: AppText.caption),
        Text(
          '${_stake * 2}',
          style: AppText.bodyStrong.copyWith(
            fontSize: _isDense ? 13 : 15,
            color: _accent,
          ),
        ),
        if (_isDense) Text(' ${t.pool}', style: AppText.caption),
        const Spacer(),
        GoldButton(
          onPressed: () => context.go('/$_gameId'),
          padding: EdgeInsets.symmetric(
            horizontal: _isDense ? 12 : 18,
            vertical: _isDense ? 7 : 10,
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              Icon(Icons.visibility_outlined, size: _isDense ? 12 : 13),
              const SizedBox(width: 6),
              Text(t.watch),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this._name,
    required this._title,
    required this._rating,
    required this._reputation,
    required this._isBot,
    required this._time,
    required this._isWhite,
    required this._isToMove,
    required this._isDense,
  });

  final String _name;

  /// GM/IM/FM/CM, or null below that — the same badge the lobby row carries.
  /// The lobby's data already held it; the card simply never asked.
  final String? _title;
  final int? _rating;

  /// The same trust score both lobby layouts show. Money is at stake on these
  /// boards too, so hiding it here was the odd one out; null keeps the row
  /// unchanged rather than claiming a score the frame did not carry.
  final int? _reputation;

  /// Whether this seat is the computer, which carries the BOT chip (EG-883).
  final bool _isBot;
  final Duration _time;
  final bool _isWhite;
  final bool _isToMove;

  /// The grid card is 300 px wide at its narrowest, where the reputation pill
  /// pushes the clock off the row — so the dense form drops it rather than
  /// letting the line overflow.
  final bool _isDense;

  @override
  Widget build(BuildContext context) {
    final isDanger = _isToMove && _time < _dangerTime;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: _isDense ? 2 : 6, horizontal: 2),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: _isWhite ? Palette.pieceWhite : Palette.pieceBlack,
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              border: Border.all(color: const Color(0x4DF8EFE9)),
            ),
          ),
          const SizedBox(width: 8),
          // On both densities: the dense card makes its room by dropping the
          // reputation pill below, and the name ellipsizes before the badge
          // or the clock would leave the row (EG-775).
          if (_title case final title?) ...[
            TitleBadge(title),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: GestureDetector(
              onTap: _name == '—'
                  ? null
                  : () => openUserProfile(context, _name),
              behavior: .opaque,
              child: MouseRegion(
                cursor: _name == '—'
                    ? MouseCursor.defer
                    : SystemMouseCursors.click,
                child: Text(
                  _name,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodyStrong,
                ),
              ),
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
          if (_reputation != null && !_isDense) ...[
            const SizedBox(width: 6),
            ReputationPill(reputation: _reputation, isDense: true),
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
      ),
    );
  }
}

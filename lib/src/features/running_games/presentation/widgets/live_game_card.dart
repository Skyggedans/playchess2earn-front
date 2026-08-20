import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

const _modeDot = {
  GameVariant.classic: Palette.yellow,
  GameVariant.crazyHouse: Palette.blue,
  GameVariant.chess960: Palette.blue,
  GameVariant.kingOfTheHill: Palette.green,
  GameVariant.atomic: Palette.red,
};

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
class LiveGameCard extends ConsumerWidget {
  const LiveGameCard({super.key, required this._snapshot});

  final GameState _snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = _snapshot.id!;
    final state = ref.watch(liveGameStateProvider(id)).value ?? _snapshot;
    final lobby = state.lobbyGame ?? _snapshot.lobbyGame;
    final variant = lobby?.variant;
    final stake = lobby == null ? 0 : moneyToDouble(lobby.bet).round();

    return GestureDetector(
      onTap: () => context.go('/$id'),
      child: SurfaceCard(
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
                  foreground: _modeDot[variant] ?? Palette.yellow,
                  radius: const BorderRadius.all(Radius.circular(8)),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    variant?.label(context) ?? '',
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodyStrong,
                  ),
                ),
                const SizedBox(width: 9),
                CoinAmount(
                  amount: '$stake',
                  size: 13,
                  style: AppText.bodyStrong,
                ),
                const Spacer(),
                Text(
                  '${context.t.home.live.liveBadge} →',
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                ),
              ],
            ),
            const SizedBox(height: 11),
            _PlayerRow(
              name: state.blackPlayerNickname ?? '—',
              rating: lobby?.blackPlayer?.rating,
              reputation: lobby?.blackPlayer?.reputation,
              time: state.blackPlayerTime,
              white: false,
              toMove: state.currentSide == .black,
            ),
            const SizedBox(height: 4),
            AspectRatio(
              aspectRatio: 1,
              child: RawBoard(gameState: state, isPreview: true),
            ),
            const SizedBox(height: 4),
            _PlayerRow(
              name: state.whitePlayerNickname ?? '—',
              rating: lobby?.whitePlayer?.rating,
              reputation: lobby?.whitePlayer?.reputation,
              time: state.whitePlayerTime,
              white: true,
              toMove: state.currentSide == .white,
            ),
            const SizedBox(height: 11),
            const Divider(height: 1, color: Palette.line),
            const SizedBox(height: 11),
            Row(
              children: [
                Coin(size: 14),
                const SizedBox(width: 6),
                Text('${context.t.home.live.win} ', style: AppText.caption),
                Text(
                  '${stake * 2}',
                  style: AppText.bodyStrong.copyWith(
                    fontSize: 15,
                    color: Palette.yellow,
                  ),
                ),
                const Spacer(),
                GoldButton(
                  onPressed: () => context.go('/$id'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisSize: .min,
                    children: [
                      Icon(Icons.visibility_outlined, size: 13),
                      const SizedBox(width: 6),
                      Text(context.t.home.live.watch),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this._name,
    required this._rating,
    required this._reputation,
    required this._time,
    required this._white,
    required this._toMove,
  });

  final String _name;
  final int? _rating;

  /// The same trust score both lobby layouts show. Money is at stake on these
  /// boards too, so hiding it here was the odd one out; null keeps the row
  /// unchanged rather than claiming a score the frame did not carry.
  final int? _reputation;
  final Duration _time;
  final bool _white;
  final bool _toMove;

  @override
  Widget build(BuildContext context) {
    final danger = _toMove && _time < _dangerTime;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      child: Row(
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
          if (_reputation != null) ...[
            const SizedBox(width: 6),
            ReputationPill(reputation: _reputation, isDense: true),
          ],
          const Spacer(),
          Icon(
            Icons.schedule,
            size: 12,
            color: danger ? Palette.redSoft : Palette.inkDim,
          ),
          const SizedBox(width: 5),
          Text(
            _fmtClock(_time),
            style: AppText.bodyStrong.copyWith(
              color: danger ? Palette.redSoft : Palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

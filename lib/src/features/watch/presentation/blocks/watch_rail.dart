import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/watch/application/providers.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_highlights.dart';

/// The swatches a nickname without an avatar falls back to. Six, as in the
/// mockup, picked from the palette so the rail cannot drift off-brand.
const _avatarSwatches = [
  Palette.yellow,
  Palette.blue,
  Palette.green,
  Palette.heartPink,
  Palette.redSoft,
  Palette.caution,
];

/// The Watch hub's side rail: the day's biggest prize pools and its biggest
/// winners, both from the backend's own aggregates rather than from whatever
/// the live snapshot happened to carry.
class WatchRail extends ConsumerWidget {
  const WatchRail({super.key, this._accent = Palette.yellow});

  final Color _accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final highlights = ref.watch(watchHighlightsProvider);

    // Stacked under the boards there is room for both cards abreast; in the
    // 320px side rail the very same widget measures its own area and stays a
    // single column without being told which layout it is in.
    return SteppedColumns(
      columns: 2,
      narrower: {Breakpoints.phone: 1},
      spacing: 14,
      runSpacing: 14,
      children: [
        TopPoolsCard(highlights: highlights, accent: _accent),
        TopEarnersCard(highlights: highlights, accent: _accent),
      ],
    );
  }
}

/// The biggest prize pools of the last 24 hours, live boards included.
class TopPoolsCard extends StatelessWidget {
  const TopPoolsCard({
    super.key,
    required this._highlights,
    this._accent = Palette.yellow,
  });

  final AsyncValue<WatchHighlights> _highlights;
  final Color _accent;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.rail;

    return _RailCard(
      icon: Icons.emoji_events_outlined,
      accent: _accent,
      title: t.poolsTitle,
      sub: t.poolsSub,
      child: switch (_highlights) {
        AsyncData(value: final data) when data.topPools.isEmpty => _RailNote(
          note: t.poolsEmpty,
        ),
        AsyncData(value: final data) => Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            for (final row in data.topPools)
              _PoolRow(row: row, accent: _accent),
          ],
        ),
        AsyncError() => _RailNote(note: t.unavailable),
        _ => const _RailSkeleton(),
      },
    );
  }
}

/// Who is up the most on money games since midnight UTC.
class TopEarnersCard extends StatelessWidget {
  const TopEarnersCard({
    super.key,
    required this._highlights,
    this._accent = Palette.yellow,
  });

  final AsyncValue<WatchHighlights> _highlights;
  final Color _accent;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.rail;

    return _RailCard(
      icon: Icons.bolt_outlined,
      accent: _accent,
      title: t.earnersTitle,
      sub: t.earnersSub,
      child: switch (_highlights) {
        AsyncData(value: final data) when data.topEarners.isEmpty => _RailNote(
          note: t.earnersEmpty,
        ),
        AsyncData(value: final data) => Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [for (final row in data.topEarners) _EarnerRow(row: row)],
        ),
        AsyncError() => _RailNote(note: t.unavailable),
        _ => const _RailSkeleton(),
      },
    );
  }
}

/// `rail-card` — the shell both boards share.
class _RailCard extends StatelessWidget {
  const _RailCard({
    required this._icon,
    required this._accent,
    required this._title,
    required this._sub,
    required this._child,
  });

  final IconData _icon;
  final Color _accent;
  final String _title;
  final String _sub;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Icon(_icon, size: 16, color: _accent),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _title,
                  style: AppText.menuTitle.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(_sub, style: AppText.captionFaint),
          const SizedBox(height: 12),
          _child,
        ],
      ),
    );
  }
}

class _PoolRow extends StatelessWidget {
  const _PoolRow({required this._row, required this._accent});

  final WatchPoolRow _row;
  final Color _accent;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.rail;
    final white = _row.whiteNickname ?? '—';
    final black = _row.blackNickname ?? '—';

    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 18,
            child: Text('${_row.rank}', style: AppText.statusLabel),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '$white vs $black',
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyBold.copyWith(fontSize: 13),
                      ),
                    ),
                    // Either seat the computer's (EG-883).
                    if (_row.whiteIsBot || _row.blackIsBot) ...[
                      const SizedBox(width: 6),
                      const BotBadge(),
                    ],
                    if (_row.isLive) ...[
                      const SizedBox(width: 6),
                      const _LiveBadge(),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${_row.variant.label(context)} · '
                  '${_row.isLive ? t.liveNow : t.finished}',
                  style: AppText.captionFaint,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          CoinAmount(
            amount: '${_row.pool.round()}',
            size: 12,
            style: AppText.captionStrong.copyWith(color: _accent),
          ),
        ],
      ),
    );

    // A finished board has nothing to spectate, so it is not offered as a tap.
    if (!_row.isLive) return _Divided(child: body);

    return _Divided(
      child: GestureDetector(
        onTap: () => context.go('/${_row.gameId}'),
        behavior: .opaque,
        child: MouseRegion(cursor: SystemMouseCursors.click, child: body),
      ),
    );
  }
}

class _EarnerRow extends StatelessWidget {
  const _EarnerRow({required this._row});

  final WatchEarnerRow _row;

  @override
  Widget build(BuildContext context) {
    return _Divided(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              child: Text('${_row.rank}', style: AppText.statusLabel),
            ),
            const SizedBox(width: 8),
            _EarnerAvatar(nickname: _row.nickname, avatarUrl: _row.avatarUrl),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(
                    _row.nickname,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodyBold.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.t.watch.rail.record(
                      count: _row.games,
                      percent: _row.winPercent,
                    ),
                    style: AppText.captionFaint,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '+${_row.profit.round()}',
              style: AppText.captionStrong.copyWith(color: Palette.green),
            ),
          ],
        ),
      ),
    );
  }
}

/// A real avatar when there is one, otherwise the initial on a swatch picked
/// from the nickname — stable, so the same player keeps the same colour.
class _EarnerAvatar extends StatelessWidget {
  const _EarnerAvatar({required this._nickname, required this._avatarUrl});

  final String _nickname;
  final String? _avatarUrl;

  @override
  Widget build(BuildContext context) {
    final url = _avatarUrl;

    if (url != null && url.isNotEmpty) {
      return UserAvatar(avatarUrl: url, size: 22);
    }

    final swatch =
        _avatarSwatches[_nickname.hashCode.abs() % _avatarSwatches.length];

    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: swatch, shape: BoxShape.circle),
      child: Text(
        _nickname.isEmpty ? '?' : _nickname[0].toUpperCase(),
        style: AppText.statusLabel.copyWith(color: Palette.onPrimary),
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: const BoxDecoration(
        color: Palette.greenFill16,
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
      child: Text(
        context.t.watch.rail.live,
        style: AppText.statusLabel.copyWith(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: Palette.green,
        ),
      ),
    );
  }
}

/// A hairline above every row but the first, exactly as the mockup draws it.
class _Divided extends StatelessWidget {
  const _Divided({required this._child});

  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: _child,
    );
  }
}

/// One line where rows would be: nothing to show, or nothing reachable.
class _RailNote extends StatelessWidget {
  const _RailNote({required this._note});

  final String _note;

  @override
  Widget build(BuildContext context) {
    return EmptyState.line(
      _note,
      padding: const EdgeInsets.symmetric(vertical: 10),
    );
  }
}

class _RailSkeleton extends StatelessWidget {
  const _RailSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        for (final _ in Iterable<int>.generate(3))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: Palette.navy3,
                borderRadius: AppRadii.brSm,
              ),
            ),
          ),
      ],
    );
  }
}

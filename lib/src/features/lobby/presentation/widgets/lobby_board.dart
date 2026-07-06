import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/green_dot.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_panel.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_game_card.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// A lobby filter chip: by game variant or by speed bucket.
sealed class _Filter {
  const _Filter();
}

class _VariantFilter extends _Filter {
  const _VariantFilter(this.variant);

  final GameVariant variant;
}

class _SpeedFilter extends _Filter {
  const _SpeedFilter(this.speed);

  final GameSpeedClass speed;
}

/// Filter chips; `null` is the leading "all" chip.
const _filters = <_Filter?>[
  null,
  _VariantFilter(.classic),
  _VariantFilter(.crazyHouse),
  _VariantFilter(.chess960),
  _SpeedFilter(.bullet),
  _SpeedFilter(.blitz),
  _SpeedFilter(.rapid),
];

String _filterLabel(BuildContext context, _Filter? f) => switch (f) {
  null => context.t.lobby.board.filterAll,
  _VariantFilter(:final variant) => variant.label(context),
  _SpeedFilter(:final speed) => speed.label(context),
};

/// Min pane width that fits the dense table; below this we reflow to cards.
const double _tableMinWidth = 720;

GameSpeedClass _speed(String tc) {
  if (tc == '∞') {
    return .classical;
  }

  final parts = tc.split('+');
  final base = int.tryParse(parts.first) ?? 0;
  final inc = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;

  return GameSpeedClass.fromTimeControl(base, inc);
}

bool _matches(LobbyRow g, _Filter? filter) => switch (filter) {
  null => true,
  _VariantFilter(:final variant) => g.mode == variant,
  _SpeedFilter(:final speed) => _speed(g.tc) == speed,
};

/// The hero of the home page: the live games list (real lobby data) with a
/// your-position strip, mode filters, pagination and Join. The Boost flow and
/// fair-play / presence indicators stay UI-only until a backend exists.
class LobbyBoard extends HookConsumerWidget {
  const LobbyBoard({super.key, required this._balance});

  final double _balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = useState<_Filter?>(null);
    final boostOpen = useState(false);
    final lobbyAsync = ref.watch(lobbyProvider);
    final myNick = ref.watch(currentUserProvider).value?.nickname;
    final now = DateTime.now();

    Future<void> join(String id) async {
      try {
        await ref.read(lobbyControllerProvider.notifier).acceptGame(id);

        if (context.mounted) {
          context.go('/$id');
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.t.lobby.board.joinError)),
          );
        }
      }
    }

    // Boost has no backend yet — acknowledge and close.
    void confirmBoost(int targetIdx) {
      boostOpen.value = false;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t.lobby.board.boostUnavailable)),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: lobbyAsync.when(
        skipLoadingOnReload: true,
        data: (lobby) {
          final page = lobby.page;
          final total = page.totalElements;
          final pageNumber = page.number;
          final totalPages = page.totalPages;

          final rows = page.content
              .map((game) => lobbyRowFrom(game, myNick, now))
              .where((g) => _matches(g, filter.value))
              .toList();

          final myRank = rows.indexWhere((g) => g.mine) + 1;
          final controller = ref.read(lobbyControllerProvider.notifier);

          return Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              _Header(total: total),
              if (myRank > 0)
                _YourPositionStrip(
                  row: rows[myRank - 1],
                  rank: myRank,
                  total: total,
                  boostOpen: boostOpen.value,
                  onToggleBoost: () => boostOpen.value = !boostOpen.value,
                ),
              _FilterRow(
                selected: filter.value,
                onSelect: (f) => filter.value = f,
              ),
              LayoutBuilder(
                builder: (context, c) {
                  final boost = boostOpen.value && myRank > 0
                      ? BoostPanel(
                          rank: myRank,
                          balance: _balance,
                          onClose: () => boostOpen.value = false,
                          onConfirm: confirmBoost,
                        )
                      : null;

                  return c.maxWidth >= _tableMinWidth
                      ? LobbyTable(rows: rows, onJoin: join, boostPanel: boost)
                      : _LobbyCardList(
                          rows: rows,
                          onJoin: join,
                          boostPanel: boost,
                        );
                },
              ),
              _Pager(
                total: total,
                pageNumber: pageNumber,
                rowCount: rows.length,
                totalPages: totalPages,
                onPrev: pageNumber > 0 ? controller.prevPage : null,
                onNext: pageNumber < totalPages - 1
                    ? controller.nextPage
                    : null,
              ),
            ],
          );
        },
        loading: () => const Padding(
          padding: EdgeInsets.all(48),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(48),
          child: Center(
            child: Text(
              context.t.lobby.board.loadError,
              style: const TextStyle(color: Palette.inkDim),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this._total});

  final int _total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          // The sort control is secondary on phones — the design drops the
          // lobby tools at narrow widths.
          final narrow = c.maxWidth < 480;

          return Row(
            children: [
              const GreenDot(),
              const SizedBox(width: 12),
              Text(context.t.lobby.title, style: AppText.h2),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.t.lobby.board.gamesWaiting(count: _total),
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
              ),
              if (!narrow) ...[const SizedBox(width: 12), const _SortPill()],
            ],
          );
        },
      ),
    );
  }
}

class _SortPill extends StatelessWidget {
  const _SortPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Text(
            '${context.t.lobby.board.sortPrefix} ',
            style: AppText.captionMedium,
          ),
          Text(context.t.lobby.board.lastUpdate, style: AppText.captionStrong),
          Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 13,
            color: Palette.inkDim,
          ),
        ],
      ),
    );
  }
}

/// The highlighted "your game" strip with rank and the boost toggle.
class _YourPositionStrip extends StatelessWidget {
  const _YourPositionStrip({
    required this._row,
    required this._rank,
    required this._total,
    required this._boostOpen,
    required this._onToggleBoost,
  });

  final LobbyRow _row;
  final int _rank;
  final int _total;
  final bool _boostOpen;
  final VoidCallback _onToggleBoost;

  @override
  Widget build(BuildContext context) {
    final info = _YourGameInfo(row: _row);

    final rankBoost = Row(
      mainAxisSize: .min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '#$_rank'),
              TextSpan(text: ' / $_total', style: AppText.caption),
            ],
          ),
          style: AppText.display.copyWith(fontSize: 20, color: Palette.yellow),
        ),
        const SizedBox(width: 14),
        _BoostButton(open: _boostOpen, onTap: _onToggleBoost),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Palette.yellowFill16, Color(0x0DE3B172)],
        ),
        border: Border(bottom: BorderSide(color: Palette.lineStrong)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          // Stack the rank+boost under the info when the strip is tight.
          if (c.maxWidth < 520) {
            return Column(
              crossAxisAlignment: .start,
              children: [info, const SizedBox(height: 8), rankBoost],
            );
          }

          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: 14),
              rankBoost,
            ],
          );
        },
      ),
    );
  }
}

class _YourGameInfo extends StatelessWidget {
  const _YourGameInfo({required this._row});

  final LobbyRow _row;

  @override
  Widget build(BuildContext context) {
    final modeLabel = _row.mode.label(context);

    return Row(
      mainAxisSize: .min,
      children: [
        GlyphBadge(
          icon: Icons.grid_view_rounded,
          boxSize: 34,
          iconSize: 18,
          background: Palette.yellowFill20,
          radius: const BorderRadius.all(Radius.circular(9)),
        ),
        const SizedBox(width: 14),
        Flexible(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: .min,
                  children: [
                    Text(
                      context.t.lobby.board.yourGame,
                      style: const TextStyle(fontSize: 13, color: Palette.ink),
                    ),
                    Text(
                      '$modeLabel ${_row.tc} · ',
                      style: AppText.captionStrong,
                    ),
                    Coin(size: 11),
                    Text(_row.stake, style: AppText.captionStrong),
                  ],
                ),
              ),
              Text(
                context.t.lobby.board.waitingForOpponent,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Palette.inkDim),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BoostButton extends StatelessWidget {
  const _BoostButton({required this._open, required this._onTap});

  final bool _open;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          gradient: _open ? null : primaryGradient,
          color: _open ? Palette.navy4 : null,
          borderRadius: const BorderRadius.all(Radius.circular(11)),
          border: Border.all(
            color: _open ? Palette.lineStrong : Colors.transparent,
          ),
        ),
        child: DefaultTextStyle.merge(
          style: AppText.captionStrong.copyWith(
            color: _open ? Palette.yellow : Palette.onPrimary,
          ),
          child: IconTheme.merge(
            data: IconThemeData(
              size: 15,
              color: _open ? Palette.yellow : Palette.onPrimary,
            ),
            child: Row(
              mainAxisSize: .min,
              children: [
                const Icon(Icons.bolt),
                const SizedBox(width: 6),
                Text(context.t.lobby.lobbyGrid.boost),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this._selected, required this._onSelect});

  final _Filter? _selected;
  final ValueChanged<_Filter?> _onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _filters
              .expand(
                (f) => [
                  if (f != null) const SizedBox(width: 6),
                  AppFilterChip(
                    label: _filterLabel(context, f),
                    selected: _selected == f,
                    onTap: () => _onSelect(f),
                  ),
                ],
              )
              .toList(),
        ),
      ),
    );
  }
}

/// The narrow-layout reflow: a column of [LobbyGameCard]s with the boost panel
/// inserted under the viewer's own card.
class _LobbyCardList extends StatelessWidget {
  const _LobbyCardList({
    required this._rows,
    required this._onJoin,
    this._boostPanel,
  });

  final List<LobbyRow> _rows;
  final ValueChanged<String> _onJoin;
  final Widget? _boostPanel;

  @override
  Widget build(BuildContext context) {
    if (_rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(
            context.t.lobby.board.noMatch,
            style: const TextStyle(color: Palette.inkDim),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: .min,
        children: _rows.indexed
            .expand(
              (e) => [
                if (e.$1 > 0) const SizedBox(height: 8),
                LobbyGameCard(game: e.$2, rank: e.$1 + 1, onJoin: _onJoin),
                if (e.$2.mine && _boostPanel != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _boostPanel,
                  ),
              ],
            )
            .toList(),
      ),
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({
    required this._total,
    required this._pageNumber,
    required this._rowCount,
    required this.totalPages,
    this._onPrev,
    this._onNext,
  });

  final int _total;
  final int _pageNumber;
  final int _rowCount;
  final int totalPages;
  final VoidCallback? _onPrev;
  final VoidCallback? _onNext;

  @override
  Widget build(BuildContext context) {
    final from = _total == 0 ? 0 : _pageNumber * _pageSize + 1;
    final to = _pageNumber * _pageSize + _rowCount;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.t.lobby.board.showing(from: from, to: to, total: _total),
              style: AppText.caption,
            ),
          ),
          PagerButton(label: '‹', active: false, onTap: _onPrev),
          const SizedBox(width: 6),
          PagerButton(label: '${_pageNumber + 1}', active: true),
          const SizedBox(width: 6),
          PagerButton(label: '›', active: false, onTap: _onNext),
        ],
      ),
    );
  }
}

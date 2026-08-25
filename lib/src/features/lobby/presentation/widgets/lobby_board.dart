import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/green_dot.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/boost_quote.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_panel.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_empty_state.dart';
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
/// your-position strip, mode filters, pagination, Join and the priority-boost
/// auction.
class LobbyBoard extends HookConsumerWidget {
  const LobbyBoard({
    super.key,
    required this._balance,
    required this._onAddFunds,
  });

  final double _balance;
  final ValueChanged<double?> _onAddFunds;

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

    Future<void> confirmBoost(String id, double amount) async {
      boostOpen.value = false;

      try {
        final boosted = await ref
            .read(lobbyControllerProvider.notifier)
            .boost(id, amount);

        if (context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  context.t.lobby.board.boostApplied(
                    pos: boosted.position ?? 1,
                  ),
                ),
              ),
            );
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.t.lobby.board.boostError)),
          );
        }
      }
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

          // Priced against the whole page, never the filtered view: a boost
          // moves the game within the real waiting list, not within the chips
          // the viewer happens to have on.
          final allRows = page.content.indexed
              .map(
                (entry) => lobbyRowFrom(
                  entry.$2,
                  myNick,
                  now,
                  fallbackPosition: page.number * pageSize + entry.$1 + 1,
                ),
              )
              .toList();

          final rows = allRows.where((g) => _matches(g, filter.value)).toList();

          final mine = allRows.where((g) => g.mine);
          final controller = ref.read(lobbyControllerProvider.notifier);
          final isFiltered = filter.value != null && allRows.isNotEmpty;
          final clearFilter = isFiltered ? () => filter.value = null : null;

          void toggleBoost() {
            final isOpening = !boostOpen.value;

            // The panel renders under your own row. If the active filter hides
            // that row, opening boost would toggle a panel with nowhere to go,
            // so the filter gives way to the action the viewer just took.
            if (isOpening && !rows.any((row) => row.mine)) {
              filter.value = null;
            }

            boostOpen.value = isOpening;
          }

          return Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              _Header(total: total),
              if (mine.isNotEmpty)
                _YourPositionStrip(
                  row: mine.first,
                  total: total,
                  isBoostOpen: boostOpen.value,
                  onToggleBoost: toggleBoost,
                ),
              _FilterRow(
                selected: filter.value,
                onSelect: (f) => filter.value = f,
              ),
              LayoutBuilder(
                builder: (context, c) {
                  final boost = boostOpen.value && mine.isNotEmpty
                      ? BoostPanel(
                          quotes: boostQuotes(rows: allRows, mine: mine.first),
                          position: mine.first.position,
                          balance: _balance,
                          onClose: () => boostOpen.value = false,
                          onConfirm: (amount) =>
                              confirmBoost(mine.first.id, amount),
                          onAddFunds: _onAddFunds,
                        )
                      : null;

                  final density = LobbyDensity.forWidth(c.maxWidth);

                  return density == .cards
                      ? _LobbyCardList(
                          rows: rows,
                          onJoin: join,
                          onClearFilter: clearFilter,
                          boostPanel: boost,
                        )
                      : LobbyTable(
                          rows: rows,
                          onJoin: join,
                          onClearFilter: clearFilter,
                          density: density,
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
        error: (_, _) =>
            _LoadError(onRetry: () => ref.invalidate(lobbyControllerProvider)),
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

/// The lobby failed to load.
///
/// It used to be a line of text and nothing else — a dead end whose only exit
/// was reloading the page. It now offers the way out, and mirrors
/// [LobbyEmptyState] so the two non-list states of this board read alike.
class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final board = context.t.lobby.board;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisSize: .min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 28,
            color: Palette.inkFaint,
          ),
          const SizedBox(height: 12),
          Text(
            board.loadError,
            textAlign: TextAlign.center,
            style: AppText.bodyStrong,
          ),
          const SizedBox(height: 14),
          GhostButton(
            onPressed: onRetry,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Text(board.retry),
          ),
        ],
      ),
    );
  }
}

/// The orderings the lobby offers. Deliberately a subset of [LobbySorting]:
/// the enum also carries fields the backend accepts but nobody would pick.
/// Fixed so the menu can be right-aligned to the pill by offset: the follower
/// anchors the menu's LEFT edge, so pulling it back by the full width is what
/// lines the two right edges up.
const _sortMenuWidth = 240.0;

const _sortOptions = [
  LobbySorting.newest,
  LobbySorting.awaiting,
  LobbySorting.bet,
  LobbySorting.reputation,
];

String _sortLabel(BuildContext context, LobbySorting? sorting) {
  final board = context.t.lobby.board;

  return switch (sorting) {
    .awaiting => board.sortLongestWaiting,
    .bet => board.sortHighestStake,
    .reputation => board.sortBestReputation,
    _ => board.sortNewest,
  };
}

/// The lobby's ordering control.
///
/// It used to be a painted dropdown with no tap handler, sitting on top of a
/// `sortBy` chain that was wired end to end and never called.
///
/// Whatever is picked here is a SECONDARY key: the backend orders by commission
/// first, so a boosted game leads regardless. The menu says so rather than
/// letting the pill imply the list follows the choice alone.
class _SortPill extends HookConsumerWidget {
  const _SortPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useMemoized(OverlayPortalController.new);
    final groupId = useMemoized(Object.new);
    final selected = ref.watch(lobbySortingSelectionProvider);

    void pick(LobbySorting sorting) {
      controller.hide();

      if (sorting == selected) return;

      ref.read(lobbyControllerProvider.notifier).sortBy(sorting);
    }

    return RawFlexDropDown(
      controller: controller,
      targetAnchor: Alignment.bottomRight,
      offset: const Offset(-_sortMenuWidth, 6),
      buttonBuilder: (context, onTap) => TapRegion(
        groupId: groupId,
        child: GestureDetector(
          onTap: onTap,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: _SortPillBody(selected: selected),
          ),
        ),
      ),
      menuBuilder: (context, _) => TapRegion(
        groupId: groupId,
        onTapOutside: (_) => controller.hide(),
        child: _SortMenu(selected: selected, onPick: pick),
      ),
    );
  }
}

class _SortPillBody extends StatelessWidget {
  const _SortPillBody({required this.selected});

  final LobbySorting? selected;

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
          Text(_sortLabel(context, selected), style: AppText.captionStrong),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 13,
            color: Palette.inkDim,
          ),
        ],
      ),
    );
  }
}

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.selected, required this.onPick});

  final LobbySorting? selected;
  final ValueChanged<LobbySorting> onPick;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: _sortMenuWidth,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: Palette.lineStrong),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            for (final option in _sortOptions)
              _SortOption(
                label: _sortLabel(context, option),
                isSelected: option == selected,
                onTap: () => onPick(option),
              ),
            const Divider(height: 13, thickness: 1, color: Palette.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              child: Text(
                context.t.lobby.board.sortBoostedFirst,
                style: AppText.captionFaint.copyWith(height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortOption extends StatelessWidget {
  const _SortOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: isSelected ? AppText.bodyStrong : AppText.body,
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_rounded, size: 15, color: Palette.yellow),
          ],
        ),
      ),
    );
  }
}

/// The highlighted "your game" strip with rank and the boost toggle.
class _YourPositionStrip extends StatelessWidget {
  const _YourPositionStrip({
    required this._row,
    required this._total,
    required this._isBoostOpen,
    required this._onToggleBoost,
  });

  final LobbyRow _row;
  final int _total;
  final bool _isBoostOpen;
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
              TextSpan(text: '#${_row.position}'),
              TextSpan(text: ' / $_total', style: AppText.caption),
            ],
          ),
          style: AppText.display.copyWith(fontSize: 20, color: Palette.yellow),
        ),
        const SizedBox(width: 14),
        _BoostButton(isOpen: _isBoostOpen, onTap: _onToggleBoost),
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
          if (c.isNarrowerThan(Breakpoints.smallPhone)) {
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
  const _BoostButton({required this._isOpen, required this._onTap});

  final bool _isOpen;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          gradient: _isOpen ? null : primaryGradient,
          color: _isOpen ? Palette.navy4 : null,
          borderRadius: const BorderRadius.all(Radius.circular(11)),
          border: Border.all(
            color: _isOpen ? Palette.lineStrong : Colors.transparent,
          ),
        ),
        child: DefaultTextStyle.merge(
          style: AppText.captionStrong.copyWith(
            color: _isOpen ? Palette.yellow : Palette.onPrimary,
          ),
          child: IconTheme.merge(
            data: IconThemeData(
              size: 15,
              color: _isOpen ? Palette.yellow : Palette.onPrimary,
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
    required this._onClearFilter,
    this._boostPanel,
  });

  final List<LobbyRow> _rows;
  final ValueChanged<String> _onJoin;
  final VoidCallback? _onClearFilter;
  final Widget? _boostPanel;

  @override
  Widget build(BuildContext context) {
    if (_rows.isEmpty) {
      return LobbyEmptyState(onClearFilter: _onClearFilter);
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: .min,
        children: _rows.indexed
            .expand(
              (e) => [
                if (e.$1 > 0) const SizedBox(height: 8),
                LobbyGameCard(game: e.$2, onJoin: _onJoin),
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
    final from = _total == 0 ? 0 : _pageNumber * pageSize + 1;
    final to = _pageNumber * pageSize + _rowCount;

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

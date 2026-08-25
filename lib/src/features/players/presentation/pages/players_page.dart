import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/green_dot.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_density.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_card.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_detail_panel.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_density_toggle.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_filter_rail.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_pager.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_table.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_type_bar.dart';

/// Below this content width the table collapses to stacked cards.
const double _tableMinWidth = Breakpoints.phone;

/// Below this content width the filter rail moves from a left column into a
/// bottom sheet opened by a "Filters" button.
const double _railMinWidth = Breakpoints.tablet;

/// The header's counts panel needs its own half before it can sit beside the
/// title. Between the phone and tablet rungs, hence its own number.
const double _headerSideBySideWidth = 640;

/// Below this content width the selected player's detail panel moves out of a
/// right-hand column and into a bottom sheet.
///
/// The number is not a preference, it is arithmetic. `AppLayout.contentMaxWidth`
/// is 1320 and the filter rail takes 244 + 24, so this board is handed at most
/// 1008px — a threshold above that would never be met and the column would be
/// dead code. [_detailRailWidth] plus its gap plus [_tableMinWidth] has to fit
/// inside it, or the table starts dropping columns to make room, which is a
/// worse trade than a sheet.
const double _detailRailWidth = 260;
const double _detailRailGap = 16;
const double _detailRailMinWidth =
    _tableMinWidth + _detailRailGap + _detailRailWidth;

/// The players leaderboard page (`/players`): a paged, sortable, filterable
/// catalog of the community with a follow toggle per row.
class PlayersPage extends StatelessWidget {
  const PlayersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.contentSidePadding,
                34,
                AppLayout.contentSidePadding,
                AppLayout.contentBottomPadding,
              ),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  const _Hero(),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= _railMinWidth) {
                        return const Row(
                          crossAxisAlignment: .start,
                          children: [
                            SizedBox(width: 244, child: PlayersFilterRail()),
                            SizedBox(width: 24),
                            Expanded(child: _Main(hasFiltersButton: false)),
                          ],
                        );
                      }

                      return const _Main(hasFiltersButton: true);
                    },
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

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final t = context.t.players;

    final text = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(t.title, style: AppText.display.copyWith(fontSize: 34, height: 1)),
        const SizedBox(height: 8),
        Text(t.subtitle, style: AppText.body.copyWith(color: Palette.inkDim)),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _headerSideBySideWidth) {
          return Row(
            children: [
              Expanded(child: text),
              const SizedBox(width: 24),
              const _CountsPanel(),
            ],
          );
        }

        return Column(
          crossAxisAlignment: .start,
          children: [text, const SizedBox(height: 18), const _CountsPanel()],
        );
      },
    );
  }
}

/// The hero counts card: total active players and how many are in a game now.
class _CountsPanel extends ConsumerWidget {
  const _CountsPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = context.t.players.hero;
    final stats = ref.watch(playersStatsProvider).value;
    final formatter = NumberFormat.decimalPattern();

    String fmt(int? value) => value == null ? '—' : formatter.format(value);

    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: .min,
          children: [
            _CountCell(value: fmt(stats?.total), label: hero.playersTotal),
            const SizedBox(width: 1, child: ColoredBox(color: Palette.line)),
            _CountCell(
              value: fmt(stats?.online),
              label: hero.onlineNow,
              isOnline: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _CountCell extends StatelessWidget {
  const _CountCell({
    required this.value,
    required this.label,
    this.isOnline = false,
  });

  final String value;
  final String label;
  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 14),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            mainAxisSize: .min,
            children: [
              if (isOnline) ...[const GreenDot(), const SizedBox(width: 10)],
              Text(
                value,
                style: AppText.display.copyWith(
                  fontSize: 28,
                  height: 1,
                  color: isOnline ? Palette.green : Palette.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label.toUpperCase(),
            style: AppText.label.copyWith(
              fontSize: 10.5,
              letterSpacing: .6,
              color: Palette.inkDim,
            ),
          ),
        ],
      ),
    );
  }
}

class _Main extends ConsumerWidget {
  const _Main({required this.hasFiltersButton});

  final bool hasFiltersButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playersAsync = ref.watch(playersControllerProvider);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _Controls(hasFiltersButton: hasFiltersButton),
        const SizedBox(height: 14),
        const PlayersTypeBar(),
        const SizedBox(height: 14),
        playersAsync.when(
          skipLoadingOnReload: true,
          data: (players) => _Board(players: players),
          loading: () => const _Status(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Palette.yellow,
              ),
            ),
          ),
          error: (_, _) => _Status(
            child: Text(
              context.t.players.board.loadError,
              style: AppText.bodyBold.copyWith(color: Palette.inkDim),
            ),
          ),
        ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.hasFiltersButton});

  final bool hasFiltersButton;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: _SearchField()),
        const SizedBox(width: 12),
        const _SortControl(),
        if (hasFiltersButton) ...[
          const SizedBox(width: 12),
          const _FiltersButton(),
        ],
      ],
    );
  }
}

class _SearchField extends HookConsumerWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(playersFilterSelectionProvider);
    final controller = useTextEditingController(text: filter.search ?? '');

    // Resync when the filter is reset (or search cleared) from elsewhere.
    ref.listen(playersFilterSelectionProvider, (_, next) {
      if ((next.search ?? '') != controller.text) {
        controller.text = next.search ?? '';
      }
    });

    void submit(String value) => ref
        .read(playersFilterSelectionProvider.notifier)
        .update(filter.copyWith(search: value.trim()));

    return TextField(
      controller: controller,
      style: AppText.body,
      textInputAction: .search,
      cursorColor: Palette.yellow,
      onSubmitted: submit,
      decoration: InputDecoration(
        hintText: context.t.players.board.searchHint,
        hintStyle: AppText.body.copyWith(color: Palette.inkFaint),
        prefixIcon: const Icon(Icons.search, size: 18, color: Palette.inkDim),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 16, color: Palette.inkDim),
                onPressed: () => submit(''),
              ),
        isDense: true,
        filled: true,
        fillColor: Palette.navy3,
        // Match the project's inputs: no light hover overlay on the fill.
        hoverColor: Palette.navy3,
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.brMd,
          borderSide: const BorderSide(color: Palette.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.brMd,
          borderSide: const BorderSide(color: Palette.lineStrong),
        ),
      ),
    );
  }
}

class _FiltersButton extends ConsumerWidget {
  const _FiltersButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isActive = ref.watch(
      playersFilterSelectionProvider.select((f) => f.isActive),
    );

    return GestureDetector(
      onTap: () => _openSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: isActive ? Palette.yellowFill16 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: isActive ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            Icon(
              Icons.tune,
              size: 16,
              color: isActive ? Palette.yellow : Palette.inkDim,
            ),
            const SizedBox(width: 8),
            Text(
              context.t.players.board.filtersButton,
              style: AppText.bodyStrong.copyWith(
                color: isActive ? Palette.yellow : Palette.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Palette.navy2,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: SafeArea(top: false, child: const PlayersFilterRail()),
        ),
      ),
    );
  }
}

/// Opens the selected player's panel as a bottom sheet, on layouts too narrow
/// for the right-hand column.
///
/// A listener rather than a branch in `build`: showing a route during a build
/// is not allowed, and `ref.listen` fires outside one. Dismissing the sheet
/// clears the selection, so re-tapping the same row opens it again instead of
/// looking dead.
class _PlayerDetailSheetHost extends ConsumerWidget {
  const _PlayerDetailSheetHost({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(selectedPlayerProvider, (previous, next) {
      if (next == null || previous?.id == next.id) return;

      _openDetailSheet(context, ref, next);
    });

    return child;
  }

  void _openDetailSheet(BuildContext context, WidgetRef ref, Player player) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Palette.navy2,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: SingleChildScrollView(
          child: SafeArea(top: false, child: PlayerDetailPanel(player: player)),
        ),
      ),
    ).whenComplete(ref.read(selectedPlayerProvider.notifier).clear);
  }
}

/// The sort dropdown (`Sort: <value>`), styled like the project's other popup
/// menus (navy card, hairline border, gold-highlighted current choice).
class _SortControl extends ConsumerWidget {
  const _SortControl();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = context.t.players.board;
    final selected = ref.watch(playersSortSelectionProvider);

    String labelFor(PlayersSort sorting) => switch (sorting) {
      .rating => board.sortRating,
      .newest => board.sortNewest,
    };

    return PopupMenuButton<PlayersSort>(
      tooltip: '',
      position: .under,
      color: Palette.navy3,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.brMd,
        side: const BorderSide(color: Palette.line),
      ),
      initialValue: selected,
      onSelected: ref.read(playersSortSelectionProvider.notifier).select,
      itemBuilder: (context) => [
        for (final option in PlayersSort.values)
          PopupMenuItem(
            value: option,
            child: Row(
              children: [
                Text(
                  labelFor(option),
                  style: AppText.bodyStrong.copyWith(
                    color: option == selected ? Palette.yellow : Palette.ink,
                  ),
                ),
                if (option == selected) ...[
                  const Spacer(),
                  const Icon(Icons.check, size: 16, color: Palette.yellow),
                ],
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: Palette.line),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            Text(
              '${board.sortLabel}:',
              style: AppText.captionStrong.copyWith(color: Palette.inkFaint),
            ),
            const SizedBox(width: 8),
            Text(
              labelFor(selected),
              style: AppText.bodyStrong.copyWith(color: Palette.yellow),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: Palette.inkDim,
            ),
          ],
        ),
      ),
    );
  }
}

class _Board extends ConsumerWidget {
  const _Board({required this.players});

  final Players players;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = players.page;
    final rows = page.content.toList();

    if (rows.isEmpty) {
      return _Status(
        child: EmptyState.line(
          context.t.players.board.empty,
          padding: EdgeInsets.zero,
        ),
      );
    }

    final controller = ref.read(playersControllerProvider.notifier);
    final hasSelection = ref.watch(selectedPlayerProvider) != null;
    final startRank = page.number * playersPageSize + 1;
    final isCompact =
        ref.watch(playersDensitySelectionProvider) == PlayersDensity.compact;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.t.players.board.resultCount(
                    count: page.totalElements,
                  ),
                  style: AppText.caption.copyWith(color: Palette.inkFaint),
                ),
              ),
              const PlayersDensityToggle(),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final board = Container(
              clipBehavior: .antiAlias,
              decoration: BoxDecoration(
                borderRadius: AppRadii.brLg,
                border: Border.all(color: Palette.line),
              ),
              child: constraints.maxWidth >= _tableMinWidth
                  ? PlayersTable(
                      players: rows,
                      startRank: startRank,
                      isCompact: isCompact,
                    )
                  : Column(
                      mainAxisSize: .min,
                      children: rows.indexed
                          .map(
                            (entry) => PlayerCard(
                              player: entry.$2,
                              rank: startRank + entry.$1,
                              isCompact: isCompact,
                            ),
                          )
                          .toList(),
                    ),
            );

            // The detail column only earns its place where there is room for
            // it beside a full table; narrower than that, a selected row opens
            // the same panel in a bottom sheet instead.
            if (constraints.maxWidth < _detailRailMinWidth) {
              return _PlayerDetailSheetHost(child: board);
            }

            // And only once a row is actually picked. A permanently-present
            // "pick somebody" box would cost the identity column ~260px for
            // the whole time nobody has, which is most of the time — the
            // nicknames start truncating and the table reads worse for it.
            if (!hasSelection) {
              return board;
            }

            return Row(
              crossAxisAlignment: .start,
              children: [
                Expanded(child: board),
                const SizedBox(width: _detailRailGap),
                const SizedBox(
                  width: _detailRailWidth,
                  child: PlayerDetailRail(),
                ),
              ],
            );
          },
        ),
        PlayersPager(
          pageNumber: page.number,
          pageSize: playersPageSize,
          rowCount: rows.length,
          totalElements: page.totalElements,
          totalPages: page.totalPages,
          onPrev: controller.prevPage,
          onNext: controller.nextPage,
        ),
      ],
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 320, child: Center(child: child));
  }
}

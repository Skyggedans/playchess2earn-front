import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/green_dot.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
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
import 'package:playchess2earn/src/features/players/presentation/widgets/players_top_earners_card.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_type_bar.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/quick_match_card.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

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
/// is 1344 and the filter rail takes 244 + 24, so this board is handed at most
/// 1076px — a threshold above that would never be met and the column would be
/// dead code. [_detailRailWidth] plus its gap plus [_tableMinWidth] has to fit
/// inside it, or the table starts dropping columns to make room, which is a
/// worse trade than a sheet.
const double _detailRailWidth = 260;
const double _detailRailGap = 16;
const double _detailRailMinWidth =
    _tableMinWidth + _detailRailGap + _detailRailWidth;

/// The gap between the stacked cards in the right column (design `.pl-rail`).
const double _railCardGap = 18;

/// Below this content width the search box takes its own line.
///
/// The design's search field asks for 200px before it gives way, and the sort
/// control and the Filters button together want most of the rest — so on a
/// phone the row wraps rather than squeezing all three.
const double _controlsSingleRowWidth = 520;

/// The players leaderboard page (`/players`): a paged, sortable, filterable
/// catalog of the community with a follow toggle per row.
class PlayersPage extends StatelessWidget {
  const PlayersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          top: 34,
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
        // Flexible cells, because seven figures in a narrow phone frame is
        // wider than the card: the label truncates before the card spills.
        child: Row(
          mainAxisSize: .min,
          children: [
            Flexible(
              child: _CountCell(
                value: fmt(stats?.total),
                label: hero.playersTotal,
              ),
            ),
            const SizedBox(width: 1, child: ColoredBox(color: Palette.line)),
            Flexible(
              child: _CountCell(
                value: fmt(stats?.online),
                label: hero.onlineNow,
                isOnline: true,
              ),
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
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: AppText.display.copyWith(
                    fontSize: 28,
                    height: 1,
                    color: isOnline ? Palette.green : Palette.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: .ellipsis,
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

    // The board subscribes to the presence ticker, not the controller: holding
    // the controller must not open a socket by itself, or the detail panel —
    // which reaches it through the selection — would open one too. A listen
    // rather than a watch, so a frame patches the rows in place instead of
    // reloading the page under the reader.
    ref.listen(playersPresenceProvider, (_, next) {
      next.whenData((updates) {
        ref.read(playersControllerProvider.notifier).applyPresence(updates);
        ref.read(selectedPlayerProvider.notifier).refreshFromPage();
      });
    });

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
            child: PfError(
              context.t.players.board.loadError,
              onRetry: () => ref.invalidate(playersControllerProvider),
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
    // The design's controls row wraps (`.pl-controls { flex-wrap: wrap }`), and
    // it has to: the search field wants 200px of its own, and "Sort: Total
    // winnings" is a good deal wider than the "Rating" this row used to open
    // on. Below the threshold the search takes its own line rather than
    // squeezing the two controls next to it into an overflow.
    return LayoutBuilder(
      builder: (context, constraints) {
        final controls = Row(
          mainAxisSize: .min,
          children: [
            const Flexible(child: _SortControl()),
            if (hasFiltersButton) ...[
              const SizedBox(width: 12),
              const _FiltersButton(),
            ],
          ],
        );

        if (constraints.maxWidth < _controlsSingleRowWidth) {
          return Column(
            crossAxisAlignment: .stretch,
            children: [
              const _SearchField(),
              const SizedBox(height: 10),
              Align(alignment: .centerLeft, child: controls),
            ],
          );
        }

        return Row(
          children: [
            const Expanded(child: _SearchField()),
            const SizedBox(width: 12),
            controls,
          ],
        );
      },
    );
  }
}

class _SearchField extends ConsumerWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.watch(playersSearchSelectionProvider);
    final notifier = ref.read(playersSearchSelectionProvider.notifier);

    return SearchField(
      hintText: context.t.players.board.searchHint,
      value: search,
      // Two speeds: typing filters as you go (debounced in the notifier, so a
      // word is one request), Enter and the clear button commit at once.
      onChanged: notifier.type,
      onSubmitted: notifier.submit,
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
    final sorting = ref.watch(playersSortSelectionProvider);

    String labelFor(PlayersSort key) => switch (key) {
      .earned => board.sortEarned,
      .rating => board.sortRating,
      .winPct => board.sortWinPct,
      .games => board.sortGames,
      .joined => board.sortNewest,
    };

    return PopupMenuButton<PlayersSort>(
      tooltip: '',
      position: .under,
      color: Palette.navy3,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.brMd,
        side: const BorderSide(color: Palette.line),
      ),
      initialValue: sorting.key,
      // Picking from the list always means "most first"; only a header click
      // asks for ascending.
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
                    color: option == sorting.key ? Palette.yellow : Palette.ink,
                  ),
                ),
                if (option == sorting.key) ...[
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
            Flexible(
              child: Text(
                labelFor(sorting.key),
                maxLines: 1,
                overflow: .ellipsis,
                style: AppText.bodyStrong.copyWith(color: Palette.yellow),
              ),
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
            // The empty state lives *inside* the frame, under the header row,
            // so the columns you are about to widen a filter for stay on
            // screen while you do it.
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
                      emptyState: const _BoardEmptyState(),
                      isCompact: isCompact,
                    )
                  : rows.isEmpty
                  ? const _BoardEmptyState()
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

            // The right column only earns its place where there is room for it
            // beside a full table; narrower than that, the cards move under
            // the pager and a selected row opens its panel in a bottom sheet.
            if (constraints.maxWidth < _detailRailMinWidth) {
              return _PlayerDetailSheetHost(child: board);
            }

            // And only once a row is actually picked. A permanently-present
            // "pick somebody" box would cost the identity column ~260px for
            // the whole time nobody has, which is most of the time — and it is
            // also what pushes the table below the width its Recent form
            // column needs.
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
        if (rows.isNotEmpty)
          PlayersPager(
            pageNumber: page.number,
            pageSize: playersPageSize,
            rowCount: rows.length,
            totalElements: page.totalElements,
            totalPages: page.totalPages,
            onPrev: controller.prevPage,
            onNext: controller.nextPage,
            onPage: controller.goToPage,
          ),
        const _RailCards(),
      ],
    );
  }
}

/// What the board says when the filters match nobody.
///
/// `EmptyState.line` cannot carry an icon — its constructor nulls one out — so
/// this is the default `.compact` form, which renders the design's magnifier
/// and the second line telling you what to widen.
class _BoardEmptyState extends StatelessWidget {
  const _BoardEmptyState();

  @override
  Widget build(BuildContext context) {
    final board = context.t.players.board;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
      child: EmptyState(
        icon: Icons.search,
        title: board.emptyTitle,
        subtitle: board.emptySubtitle,
        padding: EdgeInsets.zero,
      ),
    );
  }
}

/// The rail cards, under the board.
///
/// The design puts them in a third column, and the arithmetic says they cannot
/// go there: the board is handed at most 1076px (`AppLayout.contentMaxWidth`
/// less the filter rail), and a 286px rail beside the 260px selected-player
/// panel beside a full table is 1300. The panel is the older, tested feature
/// and the one a reader just asked for by clicking a row, so it keeps the
/// column and the cards come down here — side by side while there is room,
/// stacked below that.
///
/// Hiding them instead, which is what the design does below its own rail
/// breakpoint, would leave the screen's only "play now" call to action as dead
/// code at every width this app actually renders at.
class _RailCards extends StatelessWidget {
  const _RailCards();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _railMinWidth) {
          return const Padding(
            padding: EdgeInsets.only(top: 18),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                QuickMatchCard(),
                SizedBox(height: _railCardGap),
                PlayersTopEarnersCard(),
              ],
            ),
          );
        }

        return const Padding(
          padding: EdgeInsets.only(top: 18),
          child: Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(child: QuickMatchCard()),
              SizedBox(width: _railCardGap),
              Expanded(child: PlayersTopEarnersCard()),
            ],
          ),
        );
      },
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

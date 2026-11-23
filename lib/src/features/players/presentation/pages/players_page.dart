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
import 'package:playchess2earn/src/core/widgets/skeleton_rows.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_density.dart';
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

/// Below this content width the search leaves the title row for a line of
/// its own: the title, the counts and a 360px field want about this much.
const double _headerSideBySideWidth = 760;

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

/// The search box's width in the title row. Wide enough for the hint and a
/// long nickname; a field stretched across the whole page reads as empty.
const double _searchWidth = 360;

/// Below this content width the density toggle (and the Filters button) take
/// their own line above the rating-type chips.
const double _toolbarSingleRowWidth = 520;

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
              const SizedBox(height: 28),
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

/// The title row: "Players", the counts as one line of text beside it, and the
/// search on the right.
///
/// One row rather than the design's title-over-subtitle beside a counts card:
/// the card and the search row under it each filled half their width, and the
/// empty halves broke the line the eye reads along (EG-791).
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final title = Text(
      context.t.players.title,
      style: AppText.display.copyWith(fontSize: 34, height: 1),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _headerSideBySideWidth) {
          return Row(
            children: [
              title,
              const SizedBox(width: 20),
              // Expanded and left-aligned, not Flexible beside a Spacer: the
              // two would split the slack and the search would stop short of
              // the right edge the toggle below it ends on.
              const Expanded(
                child: Align(alignment: .centerLeft, child: _CountsLine()),
              ),
              const SizedBox(width: 24),
              const SizedBox(width: _searchWidth, child: _SearchField()),
            ],
          );
        }

        return Column(
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: [
                title,
                const SizedBox(width: 16),
                const Flexible(child: _CountsLine()),
              ],
            ),
            const SizedBox(height: 14),
            const _SearchField(),
          ],
        );
      },
    );
  }
}

/// "28 players · ● 2 online" — the counts the old hero card carried, as text.
class _CountsLine extends ConsumerWidget {
  const _CountsLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = context.t.players.hero;
    final stats = ref.watch(playersStatsProvider).value;

    if (stats == null) return const SizedBox.shrink();

    final formatter = NumberFormat.decimalPattern();
    final muted = AppText.body.copyWith(color: Palette.inkDim);

    return Row(
      mainAxisSize: .min,
      children: [
        Flexible(
          child: Text(
            hero.players(n: stats.total, count: formatter.format(stats.total)),
            maxLines: 1,
            overflow: .ellipsis,
            style: muted,
          ),
        ),
        Text('  ·  ', style: muted),
        const GreenDot(),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            hero.online(count: formatter.format(stats.online)),
            maxLines: 1,
            overflow: .ellipsis,
            style: AppText.bodyStrong.copyWith(color: Palette.green),
          ),
        ),
      ],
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
        _Toolbar(hasFiltersButton: hasFiltersButton),
        const SizedBox(height: 14),
        playersAsync.when(
          skipLoadingOnReload: true,
          data: (players) => _Board(players: players),
          loading: () => const SkeletonRows(rowCount: 6, rowHeight: 72),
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

/// The row above the board: the rating-type chips, then the density toggle
/// (and, without a rail, the Filters button) at its right end.
///
/// The chips scroll sideways inside their share rather than wrapping, so the
/// toggle always closes the row instead of leaving a hole after the last chip.
class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.hasFiltersButton});

  final bool hasFiltersButton;

  @override
  Widget build(BuildContext context) {
    // A Wrap, so on the narrowest phone, where the two together are a few
    // pixels wider than the screen, the button drops under the toggle.
    final trailing = Wrap(
      alignment: .end,
      spacing: 10,
      runSpacing: 10,
      children: [
        const PlayersDensityToggle(),
        if (hasFiltersButton) const _FiltersButton(),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // A phone has no room for both: the toggle and the button take their
        // own line above the chips rather than squeezing them to one chip.
        if (constraints.maxWidth < _toolbarSingleRowWidth) {
          return Column(
            crossAxisAlignment: .stretch,
            children: [
              Align(alignment: .centerRight, child: trailing),
              const SizedBox(height: 10),
              const PlayersTypeBar(),
            ],
          );
        }

        return Row(
          children: [
            const Expanded(child: PlayersTypeBar()),
            const SizedBox(width: 12),
            trailing,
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

        // Side by side they take the taller one's height, so the pair ends on
        // one line instead of a short card hanging beside a tall one (EG-791).
        return const Padding(
          padding: EdgeInsets.only(top: 18),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: .stretch,
              children: [
                Expanded(child: QuickMatchCard()),
                SizedBox(width: _railCardGap),
                Expanded(child: PlayersTopEarnersCard()),
              ],
            ),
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

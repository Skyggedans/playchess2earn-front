import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/h_strip.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/core/widgets/sortable_header_label.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/game_mode.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_view_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game_mapper.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/fair_play_refund_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_entry_group.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_players.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_preview.dart';

const int _pageSize = 8;

/// How the games list is currently sorted.
enum _Sort { date, opponent, result, money, kind }

/// The Games tab: the profile user's real game history, rendered by
/// [_GamesView].
class GamesTab extends ConsumerWidget {
  const GamesTab({
    super.key,
    required this.user,
    required this.userId,
    this.isOwn = false,
  });

  final ProfileUser user;
  final int userId;

  /// Whether this is the signed-in user's own profile. The export is of the
  /// *caller's* games, so on somebody else's history the button could only ever
  /// come back empty.
  final bool isOwn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(profileGamesProvider(userId))
        .when(
          data: (games) => _GamesView(
            user: user,
            isOwn: isOwn,
            userId: userId,
            games: games.map(recentGameFromProfile).toList(),
          ),
          loading: () => const _GamesPlaceholder(child: _Loading()),
          error: (_, _) => _GamesPlaceholder(
            child: EmptyState(
              title: context.t.user.profile.games.cantLoad,
              icon: Icons.cloud_off_rounded,
              action: GhostButton(
                onPressed: () => ref.invalidate(profileGamesProvider(userId)),
                child: Text(context.t.user.profile.recentGames.retry),
              ),
              padding: EdgeInsets.zero,
            ),
          ),
        );
  }
}

/// The "Download PGN" link over the history table.
///
/// It exports what the table is *showing*: filtered, sorted, and every page of
/// it — not the eight visible rows. The heading it sits in is the whole card,
/// so a button that quietly exported one page would be answering a different
/// question from the one it appears to ask.
class _PgnLink extends HookConsumerWidget {
  const _PgnLink({required this.games, required this.name});

  final List<RecentGame> games;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBusy = useState(false);

    Future<void> download() async {
      final messenger = ScaffoldMessenger.of(context);
      final t = context.t.user.profile.games.pgn;

      isBusy.value = true;

      try {
        final export = await ref
            .read(gamesPgnProvider.notifier)
            .export(
              // A row per round, so a series repeats its id; the export
              // sends each game once.
              gameIds: games.map((g) => g.id).toList(),
              filename: pgnFilename(name),
            );

        if (export.pgn.trim().isEmpty) {
          // Two different facts, and the table is already showing which one:
          // nothing got as far as being asked for, or the server found no move
          // in anything that did.
          messenger.showSnackBar(
            SnackBar(
              content: Text(export.requested == 0 ? t.noMatch : t.noMoves),
            ),
          );
        } else if (export.sent < export.requested) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                t.capped(sent: export.sent, requested: export.requested),
              ),
            ),
          );
        }
      } on Object {
        // Every failure reads the same to the person pressing it: no file. The
        // distinction between a 400, a dropped connection and a browser that
        // refused the download is not one they can act on differently.
        messenger.showSnackBar(SnackBar(content: Text(t.failed)));
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return Opacity(
      opacity: isBusy.value ? 0.5 : 1,
      child: PfCardLink(
        label: context.t.user.profile.actions.downloadPgn,
        onTap: isBusy.value ? () {} : download,
      ),
    );
  }
}

/// A card-height placeholder for the Games tab while loading or on error.
class _GamesPlaceholder extends StatelessWidget {
  const _GamesPlaceholder({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PfCard(
      title: context.t.user.profile.games.history,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(child: child),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 26,
      height: 26,
      child: CircularProgressIndicator(strokeWidth: 2.4, color: Palette.yellow),
    );
  }
}

/// The Games tab body: mode-icon tabs, a count-stat filter row, a sortable
/// header, game rows and pagination. A row is one game: a match of several
/// rounds folds into one row with its score (EG-814) that opens to a row per
/// round (EG-490), and tapping a round opens the game on it. The filters and
/// the counts are over rounds; the pages are over rows.
class _GamesView extends HookConsumerWidget {
  const _GamesView({
    required this.user,
    required this.games,
    required this.isOwn,
    required this.userId,
  });

  final ProfileUser user;
  final List<RecentGame> games;
  final bool isOwn;

  /// Whose history this is — the bookmark star writes against it.
  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = useState(allModeKey);
    final stat = useState('games');
    final page = useState(1);
    final query = useState('');
    final isSearchOpen = useState(false);
    final sort = useState(_Sort.date);
    final isAscending = useState(false);

    final byMode = games
        .where((g) => mode.value == allModeKey || g.mode == mode.value)
        .toList();

    var list = byMode.where((g) => _matchesStat(g, stat.value)).where((g) {
      final q = query.value.trim().toLowerCase();

      return q.isEmpty || g.opponent.toLowerCase().contains(q);
    }).toList();

    list = _sorted(list, sort.value, isAscending.value);

    final entries = groupMatches(list, all: games);
    final pages = (entries.length / _pageSize).ceil().clamp(1, 999);
    final current = page.value.clamp(1, pages);

    final slice = entries
        .skip((current - 1) * _pageSize)
        .take(_pageSize)
        .toList();

    void resetPage() => page.value = 1;

    void clearFilters() {
      mode.value = allModeKey;
      stat.value = 'games';
      query.value = '';
      isSearchOpen.value = false;
      resetPage();
    }

    void onSort(_Sort s) {
      if (sort.value == s) {
        isAscending.value = !isAscending.value;
      } else {
        sort.value = s;
        isAscending.value = false;
      }

      resetPage();
    }

    // Nothing has ever been played, which is NOT the same as "no game matches
    // these filters" — and it used to say exactly that, so a brand-new account
    // was told its own empty history was the fault of filters it had never
    // touched. There is also nothing here to filter, sort, search, page through
    // or export, so none of that chrome is drawn: a toolbar over an empty table
    // is furniture, not function.
    if (games.isEmpty) {
      return PfCard(
        isPadded: false,
        title: context.t.user.profile.games.history,
        child: EmptyState(
          title: context.t.user.profile.games.empty,
          subtitle: context.t.user.profile.games.emptySub,
          icon: Icons.history_rounded,
          size: .full,
          action: GoldButton(
            onPressed: () => context.go('/'),
            child: Text(context.t.user.profile.games.emptyCta),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        PfCard(
          isPadded: false,
          title: context.t.user.profile.games.history,
          action: isOwn ? _PgnLink(games: list, name: user.name) : null,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              _ModeTabs(
                selected: mode.value,
                isSearchOpen: isSearchOpen.value,
                onSelect: (m) {
                  mode.value = m;
                  resetPage();
                },
                onToggleSearch: () {
                  isSearchOpen.value = !isSearchOpen.value;
                  query.value = '';
                  resetPage();
                },
              ),
              if (isSearchOpen.value)
                _SearchField(
                  onChanged: (v) {
                    query.value = v;
                    resetPage();
                  },
                ),
              _StatFilters(
                games: byMode,
                selected: stat.value,
                onSelect: (s) {
                  stat.value = s;
                  resetPage();
                },
              ),
              _Header(
                sort: sort.value,
                isAscending: isAscending.value,
                onSort: onSort,
              ),
              if (slice.isEmpty)
                // The filters hid everything. The chrome above stays, because
                // it is what the viewer has to undo — and the way to undo it is
                // offered here rather than left as a hunt.
                EmptyState(
                  title: context.t.user.profile.games.noMatch,
                  subtitle: context.t.user.profile.games.noMatchHint,
                  icon: Icons.filter_alt_off_outlined,
                  action: GhostButton(
                    onPressed: clearFilters,
                    child: Text(context.t.user.profile.games.clearFilters),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),
                )
              else
                // The fair-play card sits UNDER the game it is about, not in a
                // separate list: the row and the correction to it are one
                // story, and splitting them makes the reader match ids by eye.
                ...slice.indexed.expand(
                  (e) => [
                    GameEntryGroup(
                      key: ValueKey(e.$2.row.id),
                      entry: e.$2,
                      row:
                          (
                            game, {
                            required isExpanded,
                            required onToggle,
                            required isRound,
                          }) => _GameRow(
                            game: game,
                            isStriped: e.$1.isOdd,
                            userId: userId,
                            isExpanded: isExpanded,
                            onToggle: onToggle,
                            isRound: isRound,
                          ),
                    ),
                    ...e.$2.rounds
                        .map(
                          (round) => switch (round.fairPlay) {
                            final refund? => FairPlayRefundCard(refund: refund),
                            _ => null,
                          },
                        )
                        .nonNulls,
                  ],
                ),
              _Pager(
                current: current,
                pages: pages,
                onSelect: (p) => page.value = p,
              ),
            ],
          ),
        ),
        // Only the player a refund was paid to is told how refunds work, and
        // only once there is one in their history to explain.
        if (isOwn && games.any((game) => game.fairPlay != null)) ...[
          const SizedBox(height: 14),
          const _FairPlayRail(),
        ],
        const SizedBox(height: 14),
        const _Footnote(),
      ],
    );
  }

  /// Whether [g] is under the count-stat filter [stat]. An annulled round is
  /// under none of wins, losses and draws: the verdict left it no result.
  static bool _matchesStat(RecentGame g, String stat) => switch (stat) {
    'games' => true,
    'wins' => g.result == .win,
    'losses' => g.result == .loss,
    'draws' => g.result == .draw,
    'bookmarks' => g.isBookmarked,
    'casual' => g.kind == .casual,
    'rated' => g.kind == .rated,
    'tournament' => g.kind == .tournament,
    _ => true,
  };

  static List<RecentGame> _sorted(
    List<RecentGame> games,
    _Sort sort,
    bool isAscending,
  ) {
    int byColumn(RecentGame a, RecentGame b) => switch (sort) {
      .date => _chronologically(a, b),
      // An opponent with no rating sorts as if unrated rather than as 1500.
      .opponent => (a.opponentRating ?? 0).compareTo(b.opponentRating ?? 0),
      .result => _resultRank(a.result).compareTo(_resultRank(b.result)),
      .money => (a.money * 100).round().compareTo((b.money * 100).round()),
      .kind => _kindRank(a.kind).compareTo(_kindRank(b.kind)),
    };

    int compare(RecentGame a, RecentGame b) {
      final order = isAscending ? byColumn(a, b) : -byColumn(a, b);

      // A tie keeps the history's own order, newest first, rather than
      // whatever an unstable sort leaves — which is what keeps the rounds of
      // a series in order under every other column.
      return order != 0 ? order : -_chronologically(a, b);
    }

    return [...games]..sort(compare);
  }

  /// An annulled round is no result at all, so it ranks below a loss.
  static int _resultRank(GameResult result) => switch (result) {
    .win => 2,
    .draw => 1,
    .loss => 0,
    .annulled => -1,
  };

  static int _kindRank(GameKind kind) => switch (kind) {
    .tournament => 2,
    .rated => 1,
    .casual => 0,
  };

  /// When each row's round ended, and among rounds that ended together, the
  /// round's number — never the row's id, which every round of a series
  /// shares (EG-490).
  static int _chronologically(RecentGame a, RecentGame b) {
    final byTime = a.playedAt.compareTo(b.playedAt);

    return byTime != 0 ? byTime : (a.round ?? 1).compareTo(b.round ?? 1);
  }
}

/// "When cheating is confirmed" (the mockup's rail beside the victim's
/// history): what happened to the refunded game above, as rules that hold for
/// every case — and where to start one.
class _FairPlayRail extends StatelessWidget {
  const _FairPlayRail();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.games.fairPlayRail;

    return PfCard(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          for (final line in [t.r1, t.r2, t.r3, t.r4]) _RailLine(text: line),
        ],
      ),
    );
  }
}

class _RailLine extends StatelessWidget {
  const _RailLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: .start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(
            Icons.check_circle_outline,
            size: 15,
            color: Palette.green,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: AppText.caption.copyWith(fontSize: 13, height: 1.5),
          ),
        ),
      ],
    );
  }
}

class _ModeTabs extends StatelessWidget {
  const _ModeTabs({
    required this.selected,
    required this.isSearchOpen,
    required this.onSelect,
    required this.onToggleSearch,
  });

  final String selected;
  final bool isSearchOpen;
  final ValueChanged<String> onSelect;
  final VoidCallback onToggleSearch;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: HStrip(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        selected: gameModeFilters.indexOf(selected),
        children: [
          ...gameModeFilters.map(
            (m) => _ModeTab(
              mode: m,
              isSelected: m == selected,
              onTap: () => onSelect(m),
            ),
          ),
          const SizedBox(width: 12),
          _IconTab(
            icon: Icons.search,
            isSelected: isSearchOpen,
            onTap: onToggleSearch,
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  final String mode;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? Palette.yellow : Palette.inkFaint;

    return GestureDetector(
      onTap: onTap,
      behavior: .opaque,
      child: Container(
        constraints: const BoxConstraints(minWidth: 48),
        padding: const EdgeInsets.fromLTRB(11, 13, 11, 11),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? Palette.yellow : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: mode == allModeKey
            ? Text(
                context.t.user.profile.modes[mode] ?? mode,
                style: AppText.bodyStrong.copyWith(
                  fontSize: 14.5,
                  color: color,
                ),
              )
            : Icon(gameModeIcon(mode), size: 20, color: color),
      ),
    );
  }
}

class _IconTab extends StatelessWidget {
  const _IconTab({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: .opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(11, 13, 11, 11),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? Palette.yellow : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: isSelected ? Palette.yellow : Palette.inkFaint,
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
      child: TextField(
        autofocus: true,
        onChanged: onChanged,
        style: AppText.body,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Palette.navy1,
          hintText: context.t.user.profile.games.searchHint,
          hintStyle: AppText.body.copyWith(color: Palette.inkFaint),
          prefixIcon: const Icon(
            Icons.search,
            size: 18,
            color: Palette.inkFaint,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
          border: OutlineInputBorder(
            borderRadius: AppRadii.brMd,
            borderSide: const BorderSide(color: Palette.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: AppRadii.brMd,
            borderSide: const BorderSide(color: Palette.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: AppRadii.brMd,
            borderSide: const BorderSide(color: Palette.lineStrong),
          ),
        ),
      ),
    );
  }
}

class _StatFilters extends StatelessWidget {
  const _StatFilters({
    required this.games,
    required this.selected,
    required this.onSelect,
  });

  final List<RecentGame> games;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    int count(bool Function(RecentGame) test) => games.where(test).length;

    final stats = <(String, String, int)>[
      ('games', context.t.user.profile.games.filterGames, games.length),
      (
        'wins',
        context.t.user.profile.games.filterWins,
        count((g) => g.result == .win),
      ),
      (
        'losses',
        context.t.user.profile.games.filterLosses,
        count((g) => g.result == .loss),
      ),
      (
        'draws',
        context.t.user.profile.games.filterDraws,
        count((g) => g.result == .draw),
      ),
      (
        'casual',
        context.t.user.profile.games.filterCasual,
        count((g) => g.kind == .casual),
      ),
      (
        'rated',
        context.t.user.profile.games.filterRated,
        count((g) => g.kind == .rated),
      ),
      (
        'tournament',
        context.t.user.profile.games.filterTournament,
        count((g) => g.kind == .tournament),
      ),
      (
        'bookmarks',
        context.t.user.profile.games.filterBookmarks,
        count((g) => g.isBookmarked),
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Palette.navy1,
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: HStrip(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        selected: stats.indexWhere((s) => s.$1 == selected),
        children: stats
            .map(
              (s) => _StatFilter(
                label: s.$2,
                count: s.$3,
                isSelected: s.$1 == selected,
                onTap: () => onSelect(s.$1),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _StatFilter extends StatelessWidget {
  const _StatFilter({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final numberColor = isSelected ? Palette.yellow : Palette.inkDim;
    final labelColor = isSelected ? Palette.yellowSoft : Palette.inkFaint;

    return GestureDetector(
      onTap: onTap,
      behavior: .opaque,
      child: Container(
        constraints: const BoxConstraints(minWidth: 86),
        padding: const EdgeInsets.fromLTRB(10, 13, 10, 11),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? Palette.yellow : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Column(
          mainAxisSize: .min,
          children: [
            Text(
              '$count',
              style: AppText.bodyStrong.copyWith(
                fontSize: 16,
                color: numberColor,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: AppText.statusLabel.copyWith(
                fontSize: 11.5,
                color: labelColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared column layout between the sort header and the rows.
class _Columns extends StatelessWidget {
  const _Columns({
    required this.width,
    required this.icon,
    required this.players,
    required this.result,
    required this.money,
    required this.kind,
    required this.date,
  });

  final double width;
  final Widget icon;
  final Widget players;
  final Widget result;
  final Widget money;
  final Widget kind;
  final Widget date;

  /// The narrowest row that still has a Result column.
  static const resultMinWidth = 560.0;

  /// The narrowest row that still has a Date column.
  static const dateMinWidth = 920.0;

  @override
  Widget build(BuildContext context) {
    final showResult = width >= resultMinWidth;
    final showKind = width >= 780;
    final showDate = width >= dateMinWidth;

    return Row(
      children: [
        SizedBox(width: 50, child: icon),
        const SizedBox(width: 12),
        Expanded(flex: 6, child: players),
        if (showResult) ...[
          const SizedBox(width: 12),
          Expanded(flex: 4, child: result),
        ],
        const SizedBox(width: 12),
        SizedBox(width: 72, child: money),
        if (showKind) ...[
          const SizedBox(width: 12),
          Expanded(flex: 3, child: kind),
        ],
        if (showDate) ...[
          const SizedBox(width: 12),
          SizedBox(width: 96, child: date),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.sort,
    required this.isAscending,
    required this.onSort,
  });

  final _Sort sort;
  final bool isAscending;
  final ValueChanged<_Sort> onSort;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          decoration: const BoxDecoration(
            color: Palette.navy1,
            border: Border(bottom: BorderSide(color: Palette.line)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          child: _Columns(
            width: constraints.maxWidth,
            icon: const SizedBox.shrink(),
            players: SortableHeaderLabel<_Sort>(
              label: context.t.user.profile.games.colOpponent,
              field: _Sort.opponent,
              active: sort,
              isAscending: isAscending,
              onTap: onSort,
            ),
            result: SortableHeaderLabel<_Sort>(
              label: context.t.user.profile.games.colResult,
              field: _Sort.result,
              active: sort,
              isAscending: isAscending,
              onTap: onSort,
            ),
            money: SortableHeaderLabel<_Sort>(
              label: context.t.user.profile.games.colMoney,
              field: _Sort.money,
              active: sort,
              isAscending: isAscending,
              onTap: onSort,
              align: .right,
            ),
            kind: SortableHeaderLabel<_Sort>(
              label: context.t.user.profile.games.colType,
              field: _Sort.kind,
              active: sort,
              isAscending: isAscending,
              onTap: onSort,
            ),
            date: SortableHeaderLabel<_Sort>(
              label: context.t.user.profile.games.colDate,
              field: _Sort.date,
              active: sort,
              isAscending: isAscending,
              onTap: onSort,
              align: .right,
            ),
          ),
        );
      },
    );
  }
}

class _GameRow extends StatelessWidget {
  const _GameRow({
    required this.game,
    required this.isStriped,
    required this.userId,
    required this.isExpanded,
    required this.onToggle,
    required this.isRound,
  });

  final RecentGame game;
  final bool isStriped;

  /// Whose history this is — the star writes against it.
  final int userId;

  /// A match row's rounds: whether they show, and what flips that. A match
  /// row toggles where any other row opens its game.
  final bool isExpanded;
  final VoidCallback? onToggle;

  /// Whether this is a round drawn under its match's row.
  final bool isRound;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return GamePreview(
          game: game,
          child: InkWell(
            onTap:
                onToggle ??
                () => GameRoute(game.id, round: game.round).go(context),
            child: Container(
              color: isStriped ? const Color(0x59171F5B) : null,
              padding: EdgeInsetsDirectional.fromSTEB(
                isRound ? 42 : 18,
                13,
                18,
                13,
              ),
              child: _Columns(
                width: width,
                icon: GameResultBadge(result: game.result),
                players: GamePlayers(
                  game: game,
                  hasResultColumn: width >= _Columns.resultMinWidth,
                  hasDateColumn: width >= _Columns.dateMinWidth,
                  isExpanded: isExpanded,
                  onToggle: onToggle,
                ),
                result: GameResultText(game: game),
                money: GameMoney(game: game),
                kind: _KindCell(game: game),
                date: _DateCell(game: game, userId: userId),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _KindCell extends StatelessWidget {
  const _KindCell({required this.game});

  final RecentGame game;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (game.kind) {
      .casual => (Palette.navy3, Palette.inkDim, 'casual'),
      .rated => (Palette.blueFill16, Palette.blueBright, 'rated'),
      .tournament => (Palette.yellowFill16, Palette.yellow, 'tournament'),
    };

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
          ),
          child: Text(
            label.toUpperCase(),
            style: AppText.label.copyWith(fontSize: 10.5, color: fg),
          ),
        ),
        if (game.tournament != null) ...[
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(
                Icons.emoji_events_outlined,
                size: 11,
                color: Palette.inkDim,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  game.tournament!,
                  overflow: .ellipsis,
                  style: AppText.caption.copyWith(fontSize: 11.5),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The bookmark star: a mark on a game to come back to.
///
/// The mockup draws it as a passive glyph beside the date, because its data is
/// fabricated. A mark nobody can set would be as dead as the column that did
/// not exist before EG-655, so here the glyph is the control — outlined when
/// the game is not marked, filled when it is.
class _BookmarkStar extends ConsumerWidget {
  const _BookmarkStar({required this.game, required this.userId});

  final RecentGame game;
  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.games;

    return Tooltip(
      message: game.isBookmarked ? t.bookmarkRemove : t.bookmarkAdd,
      child: InkResponse(
        key: E2eKeys.gameBookmark(game.id),
        // A tear-off would capture a notifier the autoDispose scope has already
        // thrown away by the time the star is tapped.
        onTap: () => ref
            .read(gameBookmarkActionsProvider.notifier)
            .toggle(
              userId: userId,
              gameId: game.id,
              isBookmarked: game.isBookmarked,
            ),
        radius: 14,
        child: Icon(
          game.isBookmarked ? Icons.star_rounded : Icons.star_outline_rounded,
          size: 14,
          color: game.isBookmarked ? Palette.yellow : Palette.inkFaint,
        ),
      ),
    );
  }
}

class _DateCell extends StatelessWidget {
  const _DateCell({required this.game, required this.userId});

  final RecentGame game;
  final int userId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .end,
      mainAxisSize: .min,
      children: [
        Row(
          mainAxisSize: .min,
          children: [
            _BookmarkStar(game: game, userId: userId),
            const SizedBox(width: 4),
            Flexible(
              child: GameDate(at: game.playedAt, align: .end),
            ),
          ],
        ),
      ],
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({
    required this.current,
    required this.pages,
    required this.onSelect,
  });

  final int current;
  final int pages;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          _Arrow(
            icon: Icons.chevron_left,
            isEnabled: current > 1,
            onTap: () => onSelect(current - 1),
          ),
          Row(
            // Named so a test can tell a page number from the many other digits
            // on a table of games.
            key: const Key('games-pager'),
            mainAxisSize: .min,
            children: _pageWindow(current, pages)
                .map(
                  (n) => n == null
                      ? const _PageGap()
                      : _PageNumber(
                          number: n,
                          isSelected: n == current,
                          onTap: () => onSelect(n),
                        ),
                )
                .toList(),
          ),
          _Arrow(
            icon: Icons.chevron_right,
            isEnabled: current < pages,
            onTap: () => onSelect(current + 1),
          ),
        ],
      ),
    );
  }
}

/// The page numbers to draw, with null for an elided run.
///
/// Every page used to be drawn, which is fine for the eight games most accounts
/// have and overflows the row at around thirty pages — a history of 520 games
/// pushed it 1072 pixels off the right edge. The ends are always reachable and
/// the current page always has its neighbours, which is the whole job of a
/// pager that cannot show everything.
List<int?> _pageWindow(int current, int pages) {
  if (pages <= 7) {
    return List.generate(pages, (i) => i + 1);
  }

  final near = <int>{
    1,
    pages,
    ...[current - 1, current, current + 1].where((n) => n > 1 && n < pages),
  }.toList()..sort();

  final window = <int?>[];

  for (final n in near) {
    // A single skipped page is drawn rather than elided: "1 … 3" hides less
    // than it costs.
    if (window.isNotEmpty) {
      final previous = window.last!;

      if (n - previous == 2) {
        window.add(previous + 1);
      } else if (n - previous > 2) {
        window.add(null);
      }
    }

    window.add(n);
  }

  return window;
}

/// The "…" between two runs of page numbers.
class _PageGap extends StatelessWidget {
  const _PageGap();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        '…',
        style: AppText.bodyStrong.copyWith(color: Palette.inkFaint),
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.icon,
    required this.isEnabled,
    required this.onTap,
  });

  final IconData icon;
  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isEnabled ? 1 : .3,
      child: GestureDetector(
        onTap: isEnabled ? onTap : null,
        behavior: .opaque,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 20, color: Palette.inkDim),
        ),
      ),
    );
  }
}

class _PageNumber extends StatelessWidget {
  const _PageNumber({
    required this.number,
    required this.isSelected,
    required this.onTap,
  });

  final int number;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: .opaque,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        width: 34,
        height: 34,
        alignment: .center,
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill16 : null,
          borderRadius: AppRadii.brSm,
        ),
        child: Text(
          '$number',
          style: AppText.captionStrong.copyWith(
            fontSize: 13.5,
            color: isSelected ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}

class _Footnote extends StatelessWidget {
  const _Footnote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text.rich(
        TextSpan(
          style: AppText.caption.copyWith(height: 1.55),
          children: [
            TextSpan(
              text: context.t.user.profile.games.footnoteCasualLead,
              style: AppText.captionStrong,
            ),
            TextSpan(text: context.t.user.profile.games.footnoteCasualRest),
            TextSpan(
              text: context.t.user.profile.games.footnoteRatedLead,
              style: AppText.captionStrong,
            ),
            TextSpan(text: context.t.user.profile.games.footnoteRatedRest),
            TextSpan(
              text: context.t.user.profile.games.footnoteTournamentLead,
              style: AppText.captionStrong,
            ),
            TextSpan(text: context.t.user.profile.games.footnoteTournamentRest),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_panel.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_game_card.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

const _filters = [
  'All',
  'Classic',
  'Crazyhouse',
  'Chess960',
  'Bullet',
  'Blitz',
  'Rapid',
];

/// Localized chip label for a filter key (kept stable for the board's filter).
String _filterLabel(BuildContext context, String f) {
  final l10n = context.t;

  return switch (f) {
    'Classic' => l10n.game.gameVariant.classic,
    'Crazyhouse' => l10n.game.gameVariant.crazyHouse,
    'Chess960' => l10n.game.gameVariant.chess960,
    'Bullet' => l10n.game.gameRating.bullet,
    'Blitz' => l10n.game.gameRating.blitz,
    'Rapid' => l10n.game.gameRating.rapid,
    _ => l10n.lobby.board.filterAll,
  };
}

/// Min pane width that fits the dense table; below this we reflow to cards.
const double _tableMinWidth = 720;

/// The hero of the home page: the live games list (real lobby data) with a
/// your-position strip, mode filters, pagination and Join. The Boost flow and
/// fair-play / presence indicators stay UI-only until a backend exists.
class LobbyBoard extends ConsumerStatefulWidget {
  const LobbyBoard({super.key, required this.balance});

  final double balance;

  @override
  ConsumerState<LobbyBoard> createState() => _LobbyBoardState();
}

class _LobbyBoardState extends ConsumerState<LobbyBoard> {
  String _filter = 'All';
  bool _boostOpen = false;

  // Populated from the provider on each build.
  List<LobbyRow> _rows = const [];
  int _total = 0;
  int _pageNumber = 0;
  int _totalPages = 1;
  int _myRank = 0;

  bool _matches(LobbyRow g) => switch (_filter) {
    'Classic' => g.mode == .classic,
    'Crazyhouse' => g.mode == .crazyHouse,
    'Chess960' => g.mode == .chess960,
    'Bullet' => _speed(g.tc) == .bullet,
    'Blitz' => _speed(g.tc) == .blitz,
    'Rapid' => _speed(g.tc) == .rapid,
    _ => true,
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

  Future<void> _join(String id) async {
    try {
      await ref.read(lobbyControllerProvider.notifier).acceptGame(id);

      if (mounted) {
        context.go('/$id');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t.lobby.board.joinError)),
        );
      }
    }
  }

  // Boost has no backend yet — acknowledge and close.
  void _confirmBoost(int targetIdx) {
    setState(() => _boostOpen = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.t.lobby.board.boostUnavailable)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lobbyAsync = ref.watch(lobbyProvider);
    final myNick = ref.watch(currentUserProvider).value?.nickname;
    final now = DateTime.now();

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
          _total = page.totalElements;
          _pageNumber = page.number;
          _totalPages = page.totalPages;
          _rows = [
            for (final game in page.content) lobbyRowFrom(game, myNick, now),
          ].where(_matches).toList();
          _myRank = _rows.indexWhere((g) => g.mine) + 1;

          final controller = ref.read(lobbyControllerProvider.notifier);

          return Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              _Header(total: _total),
              if (_myRank > 0)
                _YourPositionStrip(
                  row: _rows[_myRank - 1],
                  rank: _myRank,
                  total: _total,
                  boostOpen: _boostOpen,
                  onToggleBoost: () => setState(() => _boostOpen = !_boostOpen),
                ),
              _FilterRow(
                selected: _filter,
                onSelect: (f) => setState(() => _filter = f),
              ),
              LayoutBuilder(
                builder: (context, c) {
                  final boost = _boostOpen && _myRank > 0
                      ? BoostPanel(
                          rank: _myRank,
                          balance: widget.balance,
                          onClose: () => setState(() => _boostOpen = false),
                          onConfirm: _confirmBoost,
                        )
                      : null;

                  return c.maxWidth >= _tableMinWidth
                      ? LobbyTable(
                          rows: _rows,
                          onJoin: _join,
                          boostPanel: boost,
                        )
                      : _LobbyCardList(
                          rows: _rows,
                          onJoin: _join,
                          boostPanel: boost,
                        );
                },
              ),
              _Pager(
                total: _total,
                pageNumber: _pageNumber,
                rowCount: _rows.length,
                totalPages: _totalPages,
                onPrev: _pageNumber > 0 ? controller.prevPage : null,
                onNext: _pageNumber < _totalPages - 1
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
  const _Header({required this.total});

  final int total;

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
                  context.t.lobby.board.gamesWaiting(count: total),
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
    required this.row,
    required this.rank,
    required this.total,
    required this.boostOpen,
    required this.onToggleBoost,
  });

  final LobbyRow row;
  final int rank;
  final int total;
  final bool boostOpen;
  final VoidCallback onToggleBoost;

  @override
  Widget build(BuildContext context) {
    final info = _YourGameInfo(row: row);
    final rankBoost = Row(
      mainAxisSize: .min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '#$rank'),
              TextSpan(text: ' / $total', style: AppText.caption),
            ],
          ),
          style: AppText.display.copyWith(fontSize: 20, color: Palette.yellow),
        ),
        const SizedBox(width: 14),
        _BoostButton(open: boostOpen, onTap: onToggleBoost),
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
  const _YourGameInfo({required this.row});

  final LobbyRow row;

  @override
  Widget build(BuildContext context) {
    final modeLabel = row.mode.label(context);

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
                      '$modeLabel ${row.tc} · ',
                      style: AppText.captionStrong,
                    ),
                    Coin(size: 11),
                    Text(row.stake, style: AppText.captionStrong),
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
  const _BoostButton({required this.open, required this.onTap});

  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          gradient: open ? null : kPrimaryGradient,
          color: open ? Palette.navy4 : null,
          borderRadius: const BorderRadius.all(Radius.circular(11)),
          border: Border.all(
            color: open ? Palette.lineStrong : Colors.transparent,
          ),
        ),
        child: DefaultTextStyle.merge(
          style: AppText.captionStrong.copyWith(
            color: open ? Palette.yellow : Palette.onPrimary,
          ),
          child: IconTheme.merge(
            data: IconThemeData(
              size: 15,
              color: open ? Palette.yellow : Palette.onPrimary,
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
  const _FilterRow({required this.selected, required this.onSelect});

  final String selected;
  final ValueChanged<String> onSelect;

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
          children: [
            for (final f in _filters) ...[
              if (f != 'All') const SizedBox(width: 6),
              AppFilterChip(
                label: _filterLabel(context, f),
                selected: selected == f,
                onTap: () => onSelect(f),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The narrow-layout reflow: a column of [LobbyGameCard]s with the boost panel
/// inserted under the viewer's own card.
class _LobbyCardList extends StatelessWidget {
  const _LobbyCardList({
    required this.rows,
    required this.onJoin,
    this.boostPanel,
  });

  final List<LobbyRow> rows;
  final ValueChanged<String> onJoin;
  final Widget? boostPanel;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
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
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            LobbyGameCard(game: rows[i], rank: i + 1, onJoin: onJoin),
            if (rows[i].mine && boostPanel != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: boostPanel,
              ),
          ],
        ],
      ),
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({
    required this.total,
    required this.pageNumber,
    required this.rowCount,
    required this.totalPages,
    this.onPrev,
    this.onNext,
  });

  final int total;
  final int pageNumber;
  final int rowCount;
  final int totalPages;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final from = total == 0 ? 0 : pageNumber * pageSize + 1;
    final to = pageNumber * pageSize + rowCount;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.t.lobby.board.showing(from: from, to: to, total: total),
              style: AppText.caption,
            ),
          ),
          PagerButton(label: '‹', active: false, onTap: onPrev),
          const SizedBox(width: 6),
          PagerButton(label: '${pageNumber + 1}', active: true),
          const SizedBox(width: 6),
          PagerButton(label: '›', active: false, onTap: onNext),
        ],
      ),
    );
  }
}

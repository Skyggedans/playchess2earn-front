import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_flash.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_rating_closed.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_empty_state.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// How much of the dense table a given width can carry.
///
/// The table does not have to be all-or-nothing. The mockup drops the
/// fair-play and video columns before it gives up on rows, and that middle
/// step is what keeps a readable table in the narrow lobby column of the
/// two-column home instead of falling straight to cards.
///
/// Thresholds are on the board's own area, so the same lobby reads correctly
/// whether it is full width or sharing the row with the create-game form. The
/// mockup reflows to cards at an 860px *window*; measuring our own room puts
/// the same reflow at a narrower number, and buys a table where a
/// window-driven rule would have shown cards in a 600px column.
enum LobbyDensity {
  /// Every column.
  full,

  /// Reputation and video give way; player, mode, wait, stake and the action
  /// stay.
  tight,

  /// One card per game — a table has run out of room.
  cards;

  static const double _tightBelow = 720;
  static const double _cardsBelow = 560;

  /// The density for a board of [area] px inside a [window] px viewport.
  ///
  /// Two rules, because no single threshold serves both. `≤860` is a *page*
  /// rule: there the mockup rebuilds the row itself into a three-area grid —
  /// which is what our card already is — and pins the page to 680, so the
  /// question is what kind of page this is, not how much room the board got.
  /// Below that the area rule takes over, and it is what keeps a table in the
  /// 600px lobby column of the two-column home instead of falling to cards.
  ///
  /// Reading only the area is what put a seven-column table on an iPad: the
  /// content column was uncapped at 1344, so an 834 window handed the board 790.
  static LobbyDensity of({required double area, required double window}) {
    if (window <= Breakpoints.tablet) return .cards;

    if (area < _cardsBelow) return .cards;

    if (area < _tightBelow) return .tight;

    return .full;
  }

  bool get hasOptionalColumns => this == .full;
}

/// The table's inset from the board edge, on both sides, header and rows alike.
const _rowInset = 20.0;

/// The yellow edge that marks your own row.
const _mineEdgeWidth = 3.0;

/// The clear space on the right of every cell but the action, so a cell that
/// fills its column never runs into the next one's content — the mockup's
/// `gap: 12px` on `.lt-head, .lt-row` (`design/homepage.css:259`).
const _cellGutter = 12.0;

// Each column's share of the row, read by the header and the rows alike so the
// two cannot drift. Weighted to what a cell has to hold: the player cell
// carries an avatar, a name, YOU and a rating, and the mode a glyph, a variant
// and a time control, while reputation, stake and the action are short and
// fixed. At the 840px board of the prod lobby the old split cut both to
// "Moy…" and "Classic C…" while the stake column stood two-thirds empty.
const _playerFlex = 33;
const _reputationFlex = 14;
const _modeFlex = 25;
const _awaitingFlex = 16;
const _stakeFlex = 10;
const _videoFlex = 12;
const _actionFlex = 16;

/// The dense, wide-layout lobby table: a header row followed by one row per
/// game. [boostPanel], when given, is inserted just under the viewer's own row;
/// [onClearFilter] shapes the empty state (see [LobbyEmptyState]).
class LobbyTable extends StatelessWidget {
  const LobbyTable({
    super.key,
    required this._rows,
    required this._now,
    required this._flashedId,
    required this._onJoin,
    required this._onBoost,
    required this._boostingId,
    required this._onClearFilter,
    this._density = LobbyDensity.full,
    this._boostPanel,
  });

  final List<LobbyRow> _rows;

  /// The clock the elapsed columns read, so every row on the board agrees on
  /// what "now" is and all of them advance together.
  final DateTime _now;

  /// The row that just rose, still flashing. Null the rest of the time.
  final String? _flashedId;
  final ValueChanged<LobbyRow> _onJoin;
  final ValueChanged<String> _onBoost;

  /// The game whose boost panel is open, if any — a player may hold several
  /// waiting games, and the panel belongs to the one that was pressed.
  final String? _boostingId;
  final VoidCallback? _onClearFilter;
  final LobbyDensity _density;
  final Widget? _boostPanel;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        // Column names over no rows name nothing. The mockup's empty branch has
        // no `.lt-head` at all (`design/home-lobby.jsx:206-221`).
        if (_rows.isNotEmpty) _TableHeader(density: _density),
        if (_rows.isEmpty)
          LobbyEmptyState(onClearFilter: _onClearFilter)
        else
          ..._rows.expand(
            (game) => [
              BoostFlash(
                isActive: game.id == _flashedId,
                child: _TableRow(
                  game: game,
                  now: _now,
                  hasRisen: game.id == _flashedId,
                  onJoin: _onJoin,
                  onBoost: _onBoost,
                  boostingId: _boostingId,
                  density: _density,
                ),
              ),
              if (game.id == _boostingId && _boostPanel != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _boostPanel,
                ),
            ],
          ),
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this._density});

  final LobbyDensity _density;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: _rowInset, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          // The glyph is the design's (`#`, `design/home-lobby.jsx:259`); the
          // semantics are what it means, because "number sign" over a column
          // of positions tells a screen reader nothing.
          SizedBox(
            width: 28,
            child: Semantics(
              container: true,
              excludeSemantics: true,
              label: l10n.lobby.board.colRankSemantics,
              child: Text(
                l10n.lobby.board.colRank,
                style: AppText.label.copyWith(
                  letterSpacing: .5,
                  color: Palette.inkFaint,
                ),
              ),
            ),
          ),
          _HeaderCell(label: l10n.lobby.board.colPlayer, flex: _playerFlex),
          if (_density.hasOptionalColumns)
            _HeaderCell(
              label: l10n.lobby.board.colReputation,
              flex: _reputationFlex,
            ),
          _HeaderCell(label: l10n.lobby.board.colMode, flex: _modeFlex),
          _HeaderCell(label: l10n.lobby.board.colAwaiting, flex: _awaitingFlex),
          _HeaderCell(label: l10n.lobby.board.colStake, flex: _stakeFlex),
          if (_density.hasOptionalColumns)
            _HeaderCell(label: l10n.lobby.board.colVideo, flex: _videoFlex),
          _HeaderCell(
            label: l10n.lobby.board.colAction,
            flex: _actionFlex,
            align: TextAlign.end,
          ),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell({
    required this._label,
    required this._flex,
    this._align = TextAlign.start,
  });

  final String _label;
  final int _flex;
  final TextAlign _align;

  @override
  Widget build(BuildContext context) {
    final isTrailing = _align == TextAlign.end;

    // The rows' gutter, so a heading stops where its cells do, and scaled
    // down rather than wrapped: REPUTATION is the widest word over the
    // narrowest content, and at 720 it broke over two lines.
    return Expanded(
      flex: _flex,
      child: Padding(
        padding: EdgeInsetsDirectional.only(end: isTrailing ? 0 : _cellGutter),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: isTrailing
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: Text(
            _label.toUpperCase(),
            textAlign: _align,
            style: AppText.label.copyWith(
              letterSpacing: .5,
              color: Palette.inkFaint,
            ),
          ),
        ),
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this._game,
    required this._now,
    required this._hasRisen,
    required this._onJoin,
    required this._onBoost,
    required this._boostingId,
    required this._density,
  });

  final LobbyRow _game;
  final DateTime _now;
  final bool _hasRisen;
  final ValueChanged<LobbyRow> _onJoin;
  final ValueChanged<String> _onBoost;

  /// The game whose boost panel is open, if any — a player may hold several
  /// waiting games, and the panel belongs to the one that was pressed.
  final String? _boostingId;
  final LobbyDensity _density;

  @override
  Widget build(BuildContext context) {
    return Container(
      // The yellow edge is a border, and a border insets what it holds: without
      // giving its width back here, every cell of your row sat to the right of
      // the same cell one row up.
      padding: EdgeInsetsDirectional.fromSTEB(
        _game.mine ? _rowInset - _mineEdgeWidth : _rowInset,
        12,
        _rowInset,
        12,
      ),
      decoration: BoxDecoration(
        gradient: _game.mine
            ? const LinearGradient(
                colors: [Palette.yellowFill12, Colors.transparent],
                stops: [0, .7],
              )
            : null,
        border: BorderDirectional(
          bottom: const BorderSide(color: Palette.line),
          start: _game.mine
              ? const BorderSide(color: Palette.yellow, width: _mineEdgeWidth)
              : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Row(
              mainAxisSize: .min,
              children: [
                if (_hasRisen) ...[
                  const BoostRiseMark(),
                  const SizedBox(width: 2),
                ],
                Flexible(
                  child: Text(
                    '${_game.position}',
                    overflow: .clip,
                    style: AppText.display.copyWith(
                      fontSize: 17,
                      color: _game.mine ? Palette.yellow : Palette.inkDim,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _RowCell(
            flex: _playerFlex,
            child: _PlayerCell(game: _game, now: _now),
          ),
          if (_density.hasOptionalColumns)
            _RowCell(
              flex: _reputationFlex,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: ReputationPill(reputation: _game.reputation),
              ),
            ),
          _RowCell(
            flex: _modeFlex,
            child: ModeCell(mode: _game.mode, tc: _game.tc),
          ),
          _RowCell(
            flex: _awaitingFlex,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: WaitCell(wait: _game.wait),
            ),
          ),
          _RowCell(
            flex: _stakeFlex,
            child: CoinAmount(
              amount: _game.stake,
              size: 13,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          if (_density.hasOptionalColumns)
            _RowCell(
              flex: _videoFlex,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: VideoCell(rec: _game.rec),
              ),
            ),
          Expanded(
            flex: _actionFlex,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              // Your own row offers the action it is about. The strip above
              // has one too, but the row a boost moves was the one place that
              // offered nothing (`design/home-lobby.jsx:303-305`).
              child: _game.mine
                  ? BoostButton(
                      isOpen: _boostingId == _game.id,
                      onTap: () => _onBoost(_game.id),
                      isDense: true,
                    )
                  : switch (LobbyRatingClosed.labelOf(context, _game.id)) {
                      // GR-PRES-19: not the viewer's to join, so no button
                      // that would only be refused.
                      final range? => RatingClosedPill(label: range),
                      null => JoinButton(
                        key: E2eKeys.lobbyJoin(_game.name),
                        onTap: () => _onJoin(_game),
                      ),
                    },
            ),
          ),
        ],
      ),
    );
  }
}

/// One column of a table row, keeping [_cellGutter] clear on its right. The
/// header's columns take the same flex with no gutter, which moves no cell's
/// start — only where its content has to stop.
class _RowCell extends StatelessWidget {
  const _RowCell({required this._flex, required this._child});

  final int _flex;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: _flex,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: _cellGutter),
        child: _child,
      ),
    );
  }
}

class _PlayerCell extends StatelessWidget {
  const _PlayerCell({required this._game, required this._now});

  final LobbyRow _game;
  final DateTime _now;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PlayerAvatar(name: _game.name, isOnline: _game.isOnline),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Row(
                mainAxisSize: .min,
                children: [
                  if (_game.title case final title?) ...[
                    TitleBadge(title),
                    const SizedBox(width: 6),
                  ],
                  if (_game.backerBadgeLabel case final backer?) ...[
                    BackerBadge(label: backer, icon: _game.backerBadgeIcon),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: ProfileLink(
                      nickname: _game.name,
                      child: Text(
                        _game.name,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong,
                      ),
                    ),
                  ),
                  if (_game.mine) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: const BoxDecoration(
                        color: Palette.yellow,
                        borderRadius: BorderRadius.all(Radius.circular(5)),
                      ),
                      child: Text('YOU', style: AppText.badge),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Pill(child: Text('${_game.rating}')),
                ],
              ),
              PresenceLine(
                isOnline: _game.isOnline,
                lastSeen: _game.lastSeen,
                now: _now,
                isPromoted: _game.isPromoted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/atoms/home_atoms.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// A lobby row flattened from a real [Game] for display. Fields without a
/// backend yet (`fair`, `online`, `flags`) carry neutral placeholders.
typedef _Game = ({
  String id,
  String name,
  int rating,
  int fair,
  String mode,
  String tc,
  String stake,
  bool rec,
  int wait,
  bool online,
  bool mine,
  int flags,
});

const _variantKey = {
  GameVariant.classic: 'classic',
  GameVariant.crazyHouse: 'crazy',
  GameVariant.chess960: 'c960',
  GameVariant.kingOfTheHill: 'koth',
  GameVariant.threeCheck: 'three',
  GameVariant.atomic: 'atomic',
  GameVariant.antiChess: 'anti',
  GameVariant.horde: 'horde',
  GameVariant.racingKings: 'racing',
};

String _tcOf(Game game) {
  if (game.timeLimit == GameTimeLimit.unlimited) {
    return '∞';
  }

  return '${game.time.inMinutes}+${game.timeIncrement.inSeconds}';
}

_Game _toDisplay(Game game, String? myNickname, DateTime now) {
  final nickname = game.creator?.nickname ?? game.creatorNickname ?? '—';
  final created = game.createdAt ?? now;

  return (
    id: game.id,
    name: nickname,
    rating: game.creator?.rating ?? 0,
    // Placeholder until a fair-play score is exposed by the backend.
    fair: 10,
    mode: _variantKey[game.variant] ?? 'classic',
    tc: _tcOf(game),
    stake: game.bet.format('0'),
    rec: game.recordable,
    wait: now.difference(created).inSeconds.clamp(0, 1 << 30),
    // Presence isn't published for waiting games yet.
    online: true,
    mine: myNickname != null && nickname == myNickname,
    flags: 0,
  );
}

const _modeDot = {
  'classic': Palette.yellow,
  'crazy': Palette.blue,
  'c960': Palette.blue,
  'koth': Palette.green,
  'three': Palette.green,
  'atomic': Palette.red,
};

const _filters = [
  'All',
  'Classic',
  'Crazyhouse',
  'Chess960',
  'Bullet',
  'Blitz',
  'Rapid',
];

String _tierName(BuildContext context, String key) => switch (key) {
  'front' => context.t.home.boost.tierFrontName,
  'spot' => context.t.home.boost.tierSpotName,
  _ => context.t.home.boost.tierSurfaceName,
};

String _tierBenefit(BuildContext context, String key) => switch (key) {
  'front' => context.t.home.boost.tierFrontBenefit,
  'spot' => context.t.home.boost.tierSpotBenefit,
  _ => context.t.home.boost.tierSurfaceBenefit,
};

/// Localized chip label for a filter key (kept stable for [_matches]).
String _filterLabel(BuildContext context, String f) {
  final l10n = context.t;

  return switch (f) {
    'Classic' => l10n.game.gameVariant.classic,
    'Crazyhouse' => l10n.game.gameVariant.crazyHouse,
    'Chess960' => l10n.game.gameVariant.chess960,
    'Bullet' => l10n.game.gameRating.bullet,
    'Blitz' => l10n.game.gameRating.blitz,
    'Rapid' => l10n.game.gameRating.rapid,
    _ => l10n.home.lobby.filterAll,
  };
}

String _fmtWait(int s) {
  if (s < 60) {
    return '${s}s';
  }

  if (s < 3600) {
    return '${s ~/ 60}m ${(s % 60).toString().padLeft(2, '0')}s';
  }

  return '${s ~/ 3600}h ${((s % 3600) ~/ 60).toString().padLeft(2, '0')}m';
}

Color _waitColor(int s) => s >= 1800
    ? const Color(0xFFFF8D77)
    : s >= 300
    ? Palette.yellow
    : Palette.green;

({Color bg, Color fg}) _fairTone(int x) => x >= 8
    ? (bg: Palette.greenFill16, fg: Palette.green)
    : x >= 5
    ? (bg: Palette.yellowFill16, fg: Palette.yellow)
    : (bg: Palette.redFill16, fg: const Color(0xFFFF8D77));

/// Min pane width that fits the dense table; below this we reflow to cards.
const double _tableMinWidth = 720;

/// `.lobby` — the hero of the page: the live games list (real lobby data) with
/// a your-position strip, mode filters, pagination and Join. The Boost flow and
/// fair-play / presence indicators stay UI-only until a backend exists.
class LobbySection extends ConsumerStatefulWidget {
  const LobbySection({super.key, required this.balance});

  final double balance;

  @override
  ConsumerState<LobbySection> createState() => _LobbySectionState();
}

class _LobbySectionState extends ConsumerState<LobbySection> {
  String _filter = 'All';
  bool _boostOpen = false;

  // Populated from the provider on each build.
  List<_Game> _rows = const [];
  int _total = 0;
  int _pageNumber = 0;
  int _totalPages = 1;
  int _myRank = 0;

  bool _matches(_Game g) => switch (_filter) {
    'Classic' => g.mode == 'classic',
    'Crazyhouse' => g.mode == 'crazy',
    'Chess960' => g.mode == 'c960',
    'Bullet' => _speed(g.tc) == 'Bullet',
    'Blitz' => _speed(g.tc) == 'Blitz',
    'Rapid' => _speed(g.tc) == 'Rapid',
    _ => true,
  };

  String _speed(String tc) {
    if (tc == '∞') {
      return 'Classical';
    }

    final parts = tc.split('+');
    final base = int.tryParse(parts.first) ?? 0;
    final inc = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final est = base * 60 + 40 * inc;

    if (est < 180) {
      return 'Bullet';
    }

    if (est < 480) {
      return 'Blitz';
    }

    if (est < 1500) {
      return 'Rapid';
    }

    return 'Classical';
  }

  Future<void> _join(String id) async {
    try {
      await ref.read(lobbyControllerProvider.notifier).acceptGame(id);

      if (mounted) {
        context.go('/$id');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.t.home.lobby.joinError)));
      }
    }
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
            for (final game in page.content) _toDisplay(game, myNick, now),
          ].where(_matches).toList();
          _myRank = _rows.indexWhere((g) => g.mine) + 1;

          return Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              _head(),
              if (_myRank > 0) _yourPosition(),
              _filterRow(),
              LayoutBuilder(
                builder: (context, c) =>
                    c.maxWidth >= _tableMinWidth ? _table() : _cardList(),
              ),
              _pager(),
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
              context.t.home.lobby.loadError,
              style: const TextStyle(color: Palette.inkDim),
            ),
          ),
        ),
      ),
    );
  }

  Widget _head() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < 480;

          return Row(
            children: [
              _GreenDot(),
              const SizedBox(width: 12),
              Text(context.t.lobby.title, style: AppText.h2),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.t.home.lobby.gamesWaiting(count: _total),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: Palette.inkDim),
                ),
              ),
              // The sort control is secondary on phones — the design drops the
              // lobby tools at narrow widths.
              if (!narrow) ...[const SizedBox(width: 12), _sortPill()],
            ],
          );
        },
      ),
    );
  }

  Widget _sortPill() {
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
            '${context.t.home.lobby.sortPrefix} ',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Palette.inkDim,
            ),
          ),
          Text(
            context.t.home.lobby.lastUpdate,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Palette.ink,
            ),
          ),
          Icon(homeIcon('caret'), size: 13, color: Palette.inkDim),
        ],
      ),
    );
  }

  Widget _yourPosition() {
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
          final narrow = c.maxWidth < 520;

          if (narrow) {
            return Column(
              crossAxisAlignment: .start,
              children: [
                _yourInfo(),
                const SizedBox(height: 8),
                _yourRankBoost(),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: _yourInfo()),
              const SizedBox(width: 14),
              _yourRankBoost(),
            ],
          );
        },
      ),
    );
  }

  Widget _yourInfo() {
    final mine = _rows[_myRank - 1];
    final modeLabel = homeModeLabel(context, mine.mode);

    return Row(
      mainAxisSize: .min,
      children: [
        GlyphBadge(
          icon: homeIcon('board'),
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
                      context.t.home.lobby.yourGame,
                      style: const TextStyle(fontSize: 13, color: Palette.ink),
                    ),
                    Text(
                      '$modeLabel ${mine.tc} · ',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Palette.ink,
                      ),
                    ),
                    Coin(size: 11),
                    Text(
                      mine.stake,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Palette.ink,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                context.t.home.lobby.waitingForOpponent,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Palette.inkDim),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _yourRankBoost() {
    return Row(
      mainAxisSize: .min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '#$_myRank'),
              TextSpan(
                text: ' / $_total',
                style: const TextStyle(fontSize: 13, color: Palette.inkDim),
              ),
            ],
          ),
          style: const TextStyle(
            fontFamily: kDisplayFontFamily,
            fontSize: 20,
            color: Palette.yellow,
          ),
        ),
        const SizedBox(width: 14),
        _boostButton(filled: true),
      ],
    );
  }

  Widget _boostButton({required bool filled}) {
    final active = _boostOpen;
    final child = Row(
      mainAxisSize: .min,
      children: [
        Icon(
          homeIcon('bolt'),
          size: 15,
          color: active || filled ? null : Palette.yellow,
        ),
        const SizedBox(width: 6),
        Text(context.t.lobby.lobbyGrid.boost),
      ],
    );

    if (filled) {
      return GestureDetector(
        onTap: () => setState(() => _boostOpen = !_boostOpen),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            gradient: active ? null : kPrimaryGradient,
            color: active ? Palette.navy4 : null,
            borderRadius: const BorderRadius.all(Radius.circular(11)),
            border: Border.all(
              color: active ? Palette.lineStrong : Colors.transparent,
            ),
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: active ? Palette.yellow : Palette.onPrimary,
            ),
            child: IconTheme.merge(
              data: IconThemeData(
                size: 15,
                color: active ? Palette.yellow : Palette.onPrimary,
              ),
              child: child,
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () => setState(() => _boostOpen = !_boostOpen),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: active ? Palette.navy4 : Colors.transparent,
          borderRadius: const BorderRadius.all(Radius.circular(11)),
          border: Border.all(color: Palette.lineStrong),
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Palette.yellow,
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _filterRow() {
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
                selected: _filter == f,
                onTap: () => setState(() => _filter = f),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ---- wide table ------------------------------------------------------

  Widget _table() {
    return Column(
      mainAxisSize: .min,
      children: [
        const _TableHeader(),
        for (var i = 0; i < _rows.length; i++) ...[
          _TableRow(game: _rows[i], rank: i + 1, onJoin: _join),
          if (_rows[i].mine && _boostOpen)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _BoostPanel(
                rank: _myRank,
                balance: widget.balance,
                onClose: () => setState(() => _boostOpen = false),
                onConfirm: _confirmBoost,
              ),
            ),
        ],
      ],
    );
  }

  // ---- narrow card list ------------------------------------------------

  Widget _cardList() {
    if (_rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(
            context.t.home.lobby.noMatch,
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
          for (var i = 0; i < _rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _GameCardMobile(game: _rows[i], rank: i + 1, onJoin: _join),
            if (_rows[i].mine && _boostOpen)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _BoostPanel(
                  rank: _myRank,
                  balance: widget.balance,
                  onClose: () => setState(() => _boostOpen = false),
                  onConfirm: _confirmBoost,
                ),
              ),
          ],
        ],
      ),
    );
  }

  // Boost has no backend yet — acknowledge and close.
  void _confirmBoost(int targetIdx) {
    setState(() => _boostOpen = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.t.home.lobby.boostUnavailable)),
    );
  }

  Widget _pager() {
    final controller = ref.read(lobbyControllerProvider.notifier);
    final from = _total == 0 ? 0 : _pageNumber * pageSize + 1;
    final to = _pageNumber * pageSize + _rows.length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.t.home.lobby.showing(from: from, to: to, total: _total),
              style: const TextStyle(fontSize: 13, color: Palette.inkDim),
            ),
          ),
          _PagerButton(
            label: '‹',
            active: false,
            onTap: _pageNumber > 0 ? controller.prevPage : null,
          ),
          const SizedBox(width: 6),
          _PagerButton(label: '${_pageNumber + 1}', active: true),
          const SizedBox(width: 6),
          _PagerButton(
            label: '›',
            active: false,
            onTap: _pageNumber < _totalPages - 1 ? controller.nextPage : null,
          ),
        ],
      ),
    );
  }
}

class _GreenDot extends StatelessWidget {
  const _GreenDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Palette.green,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x2E38CC5D), blurRadius: 0, spreadRadius: 4),
        ],
      ),
    );
  }
}

class _FairPill extends StatelessWidget {
  const _FairPill({required this.fair, this.flags = 0});

  final int fair;
  final int flags;

  @override
  Widget build(BuildContext context) {
    final tone = _fairTone(fair);

    return Row(
      mainAxisSize: .min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: tone.bg,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              Icon(homeIcon('shield'), size: 12, color: tone.fg),
              const SizedBox(width: 6),
              Text(
                '$fair/10',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: tone.fg,
                ),
              ),
            ],
          ),
        ),
        if (flags > 0) ...[
          const SizedBox(width: 4),
          Container(
            constraints: const BoxConstraints(minWidth: 16),
            height: 16,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: const BoxDecoration(
              color: Color(0xFFFF5A3C),
              borderRadius: BorderRadius.all(Radius.circular(999)),
            ),
            child: Text(
              '$flags',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ModeCell extends StatelessWidget {
  const _ModeCell({required this.mode, required this.tc});

  final String mode;
  final String tc;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Icon(
          homeIcon('board'),
          size: 17,
          color: _modeDot[mode] ?? Palette.yellow,
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            homeModeLabel(context, mode),
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Palette.ink,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          tc,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Palette.inkDim,
          ),
        ),
      ],
    );
  }
}

class _WaitCell extends StatelessWidget {
  const _WaitCell({required this.wait});

  final int wait;

  @override
  Widget build(BuildContext context) {
    final color = _waitColor(wait);

    return Row(
      mainAxisSize: .min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(
          _fmtWait(wait),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _VideoCell extends StatelessWidget {
  const _VideoCell({required this.rec});

  final bool rec;

  @override
  Widget build(BuildContext context) {
    if (!rec) {
      return const Text(
        '— off',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Palette.inkFaint,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Palette.redFill16,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          const SizedBox(
            width: 7,
            height: 7,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFFF5A3C),
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            context.t.home.lobby.rec,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFFFF8D77),
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.online, this.size = 32});

  final String name;
  final bool online;
  final double size;

  static const _pieces = ['♟', '♞', '♝', '♜', '♛', '♚'];

  @override
  Widget build(BuildContext context) {
    var h = 0;

    for (final c in name.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Palette.navy3, Palette.navy2],
              ),
              borderRadius: const BorderRadius.all(Radius.circular(9)),
              border: Border.all(color: Palette.lineStrong),
            ),
            alignment: Alignment.center,
            child: Text(
              _pieces[h % _pieces.length],
              style: TextStyle(fontSize: size * 0.6, color: Palette.yellow),
            ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: online ? Palette.green : Palette.inkFaint,
                shape: BoxShape.circle,
                border: Border.all(color: Palette.navy2, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JoinButton extends StatelessWidget {
  const _JoinButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GoldButton(
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
      child: Text(context.t.home.lobby.join),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;

    Widget h(String t, int flex, {TextAlign align = TextAlign.start}) =>
        Expanded(
          flex: flex,
          child: Text(
            t.toUpperCase(),
            textAlign: align,
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: .5,
              fontWeight: FontWeight.w800,
              color: Palette.inkFaint,
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 28),
          h(l10n.home.lobby.colPlayer, 30),
          h(l10n.home.lobby.colFairPlay, 16),
          h(l10n.home.lobby.colMode, 22),
          h(l10n.home.lobby.colAwaiting, 16),
          h(l10n.home.lobby.colStake, 12),
          h(l10n.home.lobby.colVideo, 12),
          h(l10n.home.lobby.colAction, 18, align: TextAlign.right),
        ],
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.game,
    required this.rank,
    required this.onJoin,
  });

  final _Game game;
  final int rank;
  final ValueChanged<String> onJoin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        gradient: game.mine
            ? const LinearGradient(
                colors: [Palette.yellowFill12, Colors.transparent],
                stops: [0, .7],
              )
            : null,
        border: Border(
          bottom: const BorderSide(color: Palette.line),
          left: game.mine
              ? const BorderSide(color: Palette.yellow, width: 3)
              : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$rank',
              style: TextStyle(
                fontFamily: kDisplayFontFamily,
                fontSize: 17,
                color: game.mine ? Palette.yellow : Palette.inkDim,
              ),
            ),
          ),
          Expanded(flex: 30, child: _player()),
          Expanded(
            flex: 16,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: _FairPill(fair: game.fair, flags: game.flags),
            ),
          ),
          Expanded(
            flex: 22,
            child: _ModeCell(mode: game.mode, tc: game.tc),
          ),
          Expanded(
            flex: 16,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: _WaitCell(wait: game.wait),
            ),
          ),
          Expanded(
            flex: 12,
            child: CoinAmount(
              amount: game.stake,
              size: 13,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(
            flex: 12,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _VideoCell(rec: game.rec),
            ),
          ),
          Expanded(
            flex: 18,
            child: Align(
              alignment: Alignment.centerRight,
              child: game.mine
                  ? const SizedBox.shrink()
                  : _JoinButton(onTap: () => onJoin(game.id)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _player() {
    return Row(
      children: [
        _Avatar(name: game.name, online: game.online),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Row(
                mainAxisSize: .min,
                children: [
                  Flexible(
                    child: Text(
                      game.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Palette.ink,
                      ),
                    ),
                  ),
                  if (game.mine) ...[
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
                      child: const Text(
                        'YOU',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Palette.onPrimary,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Pill(child: Text('${game.rating}')),
                ],
              ),
              Text(
                game.online ? 'online' : 'offline',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: game.online ? Palette.green : Palette.inkFaint,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// `@media (max-width:860px)` reflow — rank | player | action on top, a packed
/// meta row (mode · awaiting · stake) below. Fair-play & video are dropped.
class _GameCardMobile extends StatelessWidget {
  const _GameCardMobile({
    required this.game,
    required this.rank,
    required this.onJoin,
  });

  final _Game game;
  final int rank;
  final ValueChanged<String> onJoin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 13, 16, 13),
      decoration: BoxDecoration(
        color: game.mine ? Palette.yellowFill08 : Palette.navy3,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        border: Border(
          left: game.mine
              ? const BorderSide(color: Palette.yellow, width: 3)
              : BorderSide.none,
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '$rank',
                  style: TextStyle(
                    fontFamily: kDisplayFontFamily,
                    fontSize: 16,
                    color: game.mine ? Palette.yellow : Palette.inkDim,
                  ),
                ),
              ),
              _Avatar(name: game.name, online: game.online, size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        game.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Palette.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Pill(child: Text('${game.rating}')),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              game.mine
                  ? const SizedBox.shrink()
                  : _JoinButton(onTap: () => onJoin(game.id)),
            ],
          ),
          const SizedBox(height: 9),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _ModeCell(mode: game.mode, tc: game.tc),
                _WaitCell(wait: game.wait),
                CoinAmount(
                  amount: game.stake,
                  size: 13,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PagerButton extends StatelessWidget {
  const _PagerButton({required this.label, required this.active, this.onTap});

  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = active || onTap != null;

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1 : .4,
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? Palette.yellowFill16 : Palette.navy3,
            borderRadius: AppRadii.brSm,
            border: Border.all(
              color: active ? Palette.lineStrong : Palette.line,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: active ? Palette.yellow : Palette.inkDim,
            ),
          ),
        ),
      ),
    );
  }
}

/// `.boost-inner` — the inline boost auction that expands under your row.
class _BoostPanel extends StatefulWidget {
  const _BoostPanel({
    required this.rank,
    required this.balance,
    required this.onClose,
    required this.onConfirm,
  });

  final int rank;
  final double balance;
  final VoidCallback onClose;
  final ValueChanged<int> onConfirm;

  @override
  State<_BoostPanel> createState() => _BoostPanelState();
}

class _BoostPanelState extends State<_BoostPanel> {
  static const _tiers =
      <
        ({
          String key,
          String name,
          int cost,
          int targetIdx,
          int pos,
          String speed,
          String benefit,
          bool rec,
          bool star,
        })
      >[
        (
          key: 'surface',
          name: 'Surface',
          cost: 5,
          targetIdx: 2,
          pos: 3,
          speed: '~2× faster',
          benefit: 'Back onto the first screen of the lobby.',
          rec: false,
          star: false,
        ),
        (
          key: 'front',
          name: 'Front of the list',
          cost: 10,
          targetIdx: 0,
          pos: 1,
          speed: '~5× faster',
          benefit: 'Jump to the very top — first game everyone sees.',
          rec: true,
          star: false,
        ),
        (
          key: 'spot',
          name: 'Spotlight',
          cost: 20,
          targetIdx: 0,
          pos: 1,
          speed: '~5× faster + holds',
          benefit: 'Top spot, gold-highlighted, stays up 3× longer.',
          rec: false,
          star: true,
        ),
      ];

  String _sel = 'front';

  @override
  Widget build(BuildContext context) {
    final tier = _tiers.firstWhere((t) => t.key == _sel);
    final insufficient = tier.cost > widget.balance;

    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            crossAxisAlignment: .start,
            children: [
              GlyphBadge(
                icon: homeIcon('bolt'),
                boxSize: 38,
                iconSize: 20,
                background: Palette.yellowFill20,
                radius: const BorderRadius.all(Radius.circular(10)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.t.home.boost.heading,
                  style: const TextStyle(
                    fontFamily: kDisplayFontFamily,
                    fontSize: 18,
                    color: Palette.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final t in _tiers) ...[_tierRow(t), const SizedBox(height: 9)],
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 10,
            children: insufficient
                ? [
                    BlueButton(
                      onPressed: () {},
                      child: Text(context.t.lobby.balanceCard.addFunds),
                    ),
                  ]
                : [
                    GhostButton(
                      onPressed: widget.onClose,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      child: Text(context.t.common.cancel),
                    ),
                    GoldButton(
                      onPressed: () => widget.onConfirm(tier.targetIdx),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: .min,
                        children: [
                          Text('${context.t.home.boost.to(pos: tier.pos)} · '),
                          Coin(size: 13, color: Palette.onPrimary),
                          Text(' ${tier.cost}'),
                        ],
                      ),
                    ),
                  ],
          ),
        ],
      ),
    );
  }

  Widget _tierRow(
    ({
      String key,
      String name,
      int cost,
      int targetIdx,
      int pos,
      String speed,
      String benefit,
      bool rec,
      bool star,
    })
    t,
  ) {
    final on = _sel == t.key;

    return GestureDetector(
      onTap: () => setState(() => _sel = t.key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: on ? Palette.yellowFill08 : Palette.navy2,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: on ? Palette.yellow : Palette.line,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .start,
                children: [
                  Text(
                    '${t.star ? '★' : ''}#${t.pos}',
                    style: const TextStyle(
                      fontFamily: kDisplayFontFamily,
                      fontSize: 26,
                      height: 1,
                      color: Palette.yellow,
                    ),
                  ),
                  Text(
                    'from #${widget.rank}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Palette.inkFaint,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          _tierName(context, t.key),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Palette.ink,
                          ),
                        ),
                      ),
                      if (t.rec) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: const BoxDecoration(
                            color: Palette.yellow,
                            borderRadius: BorderRadius.all(Radius.circular(6)),
                          ),
                          child: Text(
                            context.t.home.boost.recommended,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Palette.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _tierBenefit(context, t.key),
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: Palette.inkDim,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: .min,
                    children: [
                      Icon(homeIcon('clock'), size: 11, color: Palette.green),
                      const SizedBox(width: 5),
                      Text(
                        context.t.home.boost.matches(speed: t.speed),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Palette.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: .min,
              crossAxisAlignment: .end,
              children: [
                CoinAmount(
                  amount: '${t.cost}',
                  size: 14,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  context.t.home.boost.oneOff.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .3,
                    color: Palette.inkFaint,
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

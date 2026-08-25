import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/board_position_adapter.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/landing/domain/puzzle_position.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';

/// "See how it plays — no sign-up, no money." A tabbed stand with three live
/// demos: real live boards for find/watch, a bundled mate-in-one for the puzzle.
class DemosBlock extends HookWidget {
  const DemosBlock({super.key, required this._onOpenWatch});

  final VoidCallback _onOpenWatch;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.demos;
    final tab = useState<int>(0);

    return LandingSection(
      deep: true,
      maxWidth: landingWideMaxWidth,
      child: Column(
        children: [
          SectionHead(
            eyebrow: t.eyebrow,
            title: [TextSpan(text: t.title)],
            lede: t.lede,
            centered: true,
          ),
          const SizedBox(height: 34),
          _Tabs(
            index: tab.value,
            labels: [t.tabFind, t.tabWatch, t.tabPuzzle],
            onChanged: (i) => tab.value = i,
          ),
          const SizedBox(height: 18),
          _DemoFrame(
            title: switch (tab.value) {
              1 => t.watchTitle,
              2 => t.puzzleTitle,
              _ => t.findTitle,
            },
            subtitle: switch (tab.value) {
              1 => t.watchSubtitle,
              2 => t.puzzleSubtitle,
              _ => t.findSubtitle,
            },
            badge: t.badge,
            child: switch (tab.value) {
              1 => _WatchLiveDemo(onOpenWatch: _onOpenWatch),
              2 => const _SolvePuzzleDemo(),
              _ => const _FindGameDemo(),
            },
          ),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this._index,
    required this._labels,
    required this._onChanged,
  });

  final int _index;
  final List<String> _labels;
  final ValueChanged<int> _onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          for (final (index, label) in _labels.indexed)
            GestureDetector(
              onTap: () => _onChanged(index),
              behavior: .opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _index == index ? Palette.yellowFill16 : null,
                  borderRadius: const BorderRadius.all(Radius.circular(999)),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _index == index ? Palette.yellow : Palette.inkDim,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DemoFrame extends StatelessWidget {
  const _DemoFrame({
    required this._title,
    required this._subtitle,
    required this._badge,
    required this._child,
  });

  final String _title;
  final String _subtitle;
  final String _badge;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTight = constraints.isNarrowerThan(Breakpoints.smallPhone);

        return _Frame(
          title: _title,
          subtitle: _subtitle,
          badge: _badge,
          isTight: isTight,
          child: _child,
        );
      },
    );
  }
}

/// The frame itself, once it knows how much room it has.
class _Frame extends StatelessWidget {
  const _Frame({
    required this._title,
    required this._subtitle,
    required this._badge,
    required this._isTight,
    required this._child,
  });

  final String _title;
  final String _subtitle;
  final String _badge;
  final bool _isTight;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Palette.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    mainAxisSize: .min,
                    children: [
                      Text(
                        _title,
                        style: AppText.bodyStrong.copyWith(fontSize: 15),
                      ),
                      if (!_isTight) ...[
                        const SizedBox(height: 2),
                        Text(_subtitle, style: AppText.captionFaint),
                      ],
                    ],
                  ),
                ),
                Pill(
                  background: Palette.navy3,
                  foreground: Palette.inkDim,
                  child: Text(_badge),
                ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(20), child: _child),
        ],
      ),
    );
  }
}

/// The top live game, shown board-first, with a jump to the full Watch hub.
class _WatchLiveDemo extends ConsumerWidget {
  const _WatchLiveDemo({required this.onOpenWatch});

  final VoidCallback onOpenWatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.landing.demos;
    final game = _topLiveGame(ref);

    if (game == null) {
      return _DemoEmpty(label: t.watchNoLive);
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: LiveGameCard(key: ValueKey(game.id), snapshot: game),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: onOpenWatch,
            behavior: .opaque,
            child: Text(
              '${t.watchOpen} →',
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
        ),
      ],
    );
  }
}

/// Real stake presets over a real live board — a guest can't be matched, so the
/// demo surfaces a live game at a similar stake instead of faking matchmaking.
class _FindGameDemo extends HookConsumerWidget {
  const _FindGameDemo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.landing.demos;
    final stake = useState<int>(10);
    final isSearching = useState<bool>(false);
    final game = _topLiveGame(ref);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(t.findStakeLabel, style: AppText.label),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final amount in const [5, 10, 25, 50])
              AppFilterChip(
                label: '$amount',
                selected: stake.value == amount,
                onTap: () => stake.value = amount,
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (!isSearching.value)
          GoldButton(
            expand: true,
            onPressed: () => isSearching.value = true,
            child: Text(t.findSearchBtn),
          )
        else if (game == null)
          _DemoEmpty(label: t.findNoLive)
        else ...[
          Text(t.findResultLead, style: AppText.caption),
          const SizedBox(height: 12),
          LiveGameCard(key: ValueKey(game.id), snapshot: game),
        ],
      ],
    );
  }
}

/// The landing's solve-a-puzzle demo.
///
/// Really solvable: the board offers legal moves and the visitor has to find
/// the key one. It runs on a puzzle fetched from the public demo endpoint,
/// which is the one place a solution is allowed to reach a client — nothing
/// here is rated, scored or paid, so there is nothing to protect.
///
/// The two bundled positions stay as the fallback. A marketing page must render
/// something even when the backend is unreachable, and a visitor should never
/// meet a broken widget as their first impression.
class _SolvePuzzleDemo extends HookConsumerWidget {
  const _SolvePuzzleDemo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.landing.demos;
    final fetched = ref.watch(puzzleDemoProvider).asData?.value;
    final index = useState<int>(0);
    final isSolved = useState<bool>(false);
    final isWrong = useState<bool>(false);

    final bundled = demoPuzzles[index.value % demoPuzzles.length];
    final fen = fetched?.fen ?? bundled.fen;
    final solution = fetched?.solutionUci.firstOrNull;

    // Without a fetched solution there is nothing to check a move against, so
    // the bundled fallback keeps the original reveal-the-answer behaviour.
    final isInteractive = solution != null && !isSolved.value;

    final boardState = isInteractive
        ? positionStateFromFen(fen)
        : GameState(
            receivedAt: DateTime.fromMillisecondsSinceEpoch(0),
            fen: isSolved.value && fetched == null ? bundled.solvedFen : fen,
            isSpectator: true,
          );

    void reset() {
      index.value = index.value + 1;
      isSolved.value = false;
      isWrong.value = false;
      ref.invalidate(puzzleDemoProvider);
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: AspectRatio(
              aspectRatio: 1,
              child: RawBoard(
                key: ValueKey('${index.value}-${isSolved.value}-$fen'),
                gameState: boardState,
                isPreview: !isInteractive,
                onMove: isInteractive
                    ? (from, to, uci, {promotion, isDrop}) {
                        if (uci.startsWith(solution.substring(0, 4))) {
                          isSolved.value = true;
                          isWrong.value = false;
                        } else {
                          isWrong.value = true;
                        }
                      }
                    : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(
              isSolved.value
                  ? Icons.check_circle
                  : (isWrong.value ? Icons.close : Icons.bolt),
              size: 16,
              color: isSolved.value
                  ? Palette.green
                  : (isWrong.value ? Palette.red : Palette.yellow),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isSolved.value
                    ? t.puzzleSolved
                    : (isWrong.value ? t.puzzleWrong : t.puzzlePrompt),
                style: AppText.caption.copyWith(
                  color: isSolved.value
                      ? Palette.green
                      : (isWrong.value ? Palette.red : Palette.inkDim),
                ),
              ),
            ),
            Pill(child: Text(t.puzzleLabel)),
          ],
        ),
        const SizedBox(height: 16),
        if (!isSolved.value && solution == null)
          GoldButton(
            expand: true,
            onPressed: () => isSolved.value = true,
            child: Text(t.puzzleShowSolution),
          )
        else if (isSolved.value) ...[
          GhostButton(
            expand: true,
            onPressed: reset,
            child: Text(t.puzzleAnother),
          ),
          const SizedBox(height: 10),
          // Where a convinced visitor is handed over to the real thing.
          GoldButton(
            expand: true,
            onPressed: () => const PuzzlesRoute().go(context),
            child: Text(t.puzzlePlayForMoney),
          ),
        ],
      ],
    );
  }
}

class _DemoEmpty extends StatelessWidget {
  const _DemoEmpty({required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return EmptyState.line(
      _label,
      padding: const EdgeInsets.symmetric(vertical: 40),
    );
  }
}

GameState? _topLiveGame(WidgetRef ref) {
  final live =
      ref.watch(liveGamesProvider).value ?? const IListConst<GameState>([]);

  return live.where((g) => g.id != null && g.fen != null).firstOrNull;
}

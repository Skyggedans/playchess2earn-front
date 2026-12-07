import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/network/api/not_found.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/game/application/game_connection.dart';
import 'package:playchess2earn/src/features/game/application/game_layout_controller.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/analysis_board_position.dart';
import 'package:playchess2earn/src/features/game/presentation/game_analytics_listener.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_refusal_listener.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/first_move_call.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_sound_effects.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/pocket_bar.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/result_popup.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/review_sticky_board.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/seat_order.dart';
import 'package:playchess2earn/src/features/recording/integration/media_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// Terminal statuses where the post-game analysis replaces the live side rail.
bool _isFinished(GameStatus? status) => status?.isFinished ?? false;

/// The game page lays out into three responsive tiers, mirroring the improved
/// mockup's breakpoints:
///
/// * **desktop** (above `Breakpoints.wide`): a three-column grid
///   (video/waiting · board · history/chat), the content capped to the same
///   width as the home page so a maximised browser doesn't stretch the board
///   edge-to-edge.
/// * **tablet** (up to `Breakpoints.wide`): board on the left, a single side
///   rail on the right (chat, video, waiting/spectators).
/// * **mobile** (up to `Breakpoints.phone`): one stacked column.
///
/// The mockup starts the desktop grid at 1024, but it was drawn at 1440 and
/// never checked at its own edge: two 300px rails plus the wide info bar do
/// not fit a 1025px window, and the board they leave is narrower than the
/// tablet tier's. The grid waits for the room it needs.
///
/// The tier is read from the window rather than the page's own area: it is a
/// question about the device — whether there is a bottom tab bar at all — not
/// about how much room this particular subtree happens to have.
///
/// On the tablet and desktop tiers the board is fitted to the window's height
/// as well ([_FittedBoard]). The mockup sizes it by width alone, which on a
/// laptop put the bottom ranks — and a crazyhouse player's own hand — below
/// the fold, under clocks that scrolled away once you went looking.
class GamePage extends HookConsumerWidget {
  const GamePage({super.key, required this._gameId, this._round, this._tab});

  /// Per-tier content cap + horizontal padding. Desktop reuses the shared
  /// [AppLayout] content tokens (matching the home page); the narrower tiers
  /// follow the mockup.
  static const double _tabletMaxWidth = 1000;
  static const double _tabletPadding = 16;
  static const double _mobileMaxWidth = 620;
  static const double _mobilePadding = 10;

  /// Width of the desktop side columns and the tablet side rail.
  static const double _leftColumnWidth = 298;
  static const double _rightColumnWidth = 320;
  static const double _railWidth = 340;

  /// Largest board edge on the tablet tier, matching the mockup.
  static const double _tabletBoardMax = 560;

  /// The narrowest a board gets to fit a short window — about 430 pixels on
  /// screen at the app's zoom. Below it the page scrolls, as it always did.
  static const double _minFittedBoardWidth = 360;

  final String _gameId;

  /// The round of a series a link named (`/<id>?round=n`), for the post-game
  /// analysis to open on — see [AnalysisCursor.openLinkedRound].
  final int? _round;

  /// The phone section a link named (`?tab=game|chat|analysis`) to open on —
  /// see [_MobileTab.fromQuery].
  final String? _tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    _useLinkedRound(context, ref, _gameId, _round);

    // A piece set down, a piece taken, a check, the end (EG-733).
    listenForGameSounds(ref, _gameId);
    useLowTimeTick(ref, _gameId);

    // Its start and its finish, for GA4's funnel (EG-871).
    listenForGameAnalytics(ref, _gameId);

    final feed = ref.watch(gameStateFeedProvider(_gameId));

    // A non-existent game id 404s when its lobby record loads — bounce to the
    // global not-found page instead of holding on a board that never arrives.
    if (isNotFoundError(feed.error)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) const NotFoundRoute().go(context);
      });

      return const SizedBox.shrink();
    }

    // An error that is not a 404 must not read as "still loading". The feed
    // decodes the whole lobby, so one unrecognised enum value on the wire —
    // GameType.TOURNAMENT was missing here for the life of the arena — throws,
    // never emits, and leaves the page on a spinner that never resolves. The
    // same shape would appear for any transport or decode failure, which is
    // exactly the case where a person needs to be told rather than left waiting.
    if (feed.hasError && !feed.hasValue) {
      return _GameUnavailable(
        onRetry: () => ref.invalidate(gameStateFeedProvider(_gameId)),
      );
    }

    // Until the first game state arrives, hold on a single page loader rather
    // than the full board skeleton with its many sub-spinners — so a
    // non-existent game never flashes an empty table before bouncing to /404,
    // and a real game's initial load reads as one clean spinner.
    if (!feed.hasValue) {
      return const _GameLoading();
    }

    final status = feed.requireValue.status;

    // While the table is open, the side rails swap to the pre-game layout: the
    // waiting room replaces the spectators panel, and the (still empty) move
    // history is hidden so only the chat remains.
    final isWaiting = status == GameStatus.waitingForOpponent;

    // ...but the waiting room is for the player whose table it is. A visitor
    // gets the spectators panel as usual, rather than the dead slot they used
    // to get: the page picked the waiting room, and the waiting room renders
    // nothing for anyone but a player.
    final isWaitingRoom = isWaiting && !feed.requireValue.isSpectator;

    // Once the game ends the side rail switches to the post-game analysis
    // (result, advantage graph, analysed moves, accuracy).
    final isFinished = _isFinished(status);

    // Anchor the popup-dismissed state on the stable page element so it isn't
    // disposed (and the popup re-shown) when a breakpoint change rebuilds the
    // board into a different layout subtree.
    ref.watch(resultPopupDismissedProvider(_gameId));

    // The same for the feeds a viewer hid and the players they muted: the
    // controls and the tiles they act on move between subtrees as the tier
    // changes.
    ref
      ..watch(videoHiddenProvider(_gameId))
      ..watch(mutedPlayersProvider(_gameId));

    final width = MediaQuery.sizeOf(context).width;

    final Widget body;

    // The mobile tier owns its own scroll + a pinned bottom tab bar, so it isn't
    // wrapped in the shared scroll view.
    if (width <= Breakpoints.phone) {
      body = _MobileLayout(
        gameId: _gameId,
        initialTab: _MobileTab.fromQuery(_tab),
        isWaiting: isWaiting,
        isWaitingRoom: isWaitingRoom,
        isFinished: isFinished,
      );
    } else {
      final isDesktop = width > Breakpoints.wide;

      // The height the page scrolls in is what the board is fitted to.
      body = LayoutBuilder(
        builder: (context, constraints) {
          final viewportHeight = constraints.maxHeight;

          // The tablet tier runs its own width ladder, so it names its gutter;
          // the desktop tier takes the page's, like every other screen.
          final (double maxWidth, double? hPadding, Widget layout) = isDesktop
              ? (
                  AppLayout.contentMaxWidth,
                  null,
                  _DesktopLayout(
                    gameId: _gameId,
                    isWaiting: isWaiting,
                    isWaitingRoom: isWaitingRoom,
                    isFinished: isFinished,
                    viewportHeight: viewportHeight,
                  ),
                )
              : (
                  _tabletMaxWidth,
                  _tabletPadding,
                  _TabletLayout(
                    gameId: _gameId,
                    isWaiting: isWaiting,
                    isWaitingRoom: isWaitingRoom,
                    isFinished: isFinished,
                    viewportHeight: viewportHeight,
                  ),
                );

          return SingleChildScrollView(
            scrollDirection: .vertical,
            child: PageContent(
              top: AppSpacing.page,
              maxWidth: maxWidth,
              sidePadding: hPadding,
              child: layout,
            ),
          );
        },
      );
    }

    // The game-over result is a page-level modal layered over the whole page
    // (not just the board), so it dims everything behind it until dismissed.
    return Stack(
      children: [
        body,
        if (isFinished) Positioned.fill(child: _ResultOverlay(gameId: _gameId)),
        GameRefusalListener(gameId: _gameId),
      ],
    );
  }
}

/// Points the post-game analysis at the [round] a link named, if any.
///
/// Weighed once, against the first game state the page sees, and before the
/// page is laid out with it: the analysis reads the cursor on its very first
/// build, and a round set after that would show the series' last round on the
/// way to the linked one. Once only, so a link to a live game never lies in
/// wait to pull the analysis off the round that ends later.
void _useLinkedRound(
  BuildContext context,
  WidgetRef ref,
  String gameId,
  int? round,
) {
  final isSettled = useRef(false);

  void open(GameState game) {
    if (round == null || isSettled.value) return;

    isSettled.value = true;

    ref
        .read(analysisCursorProvider(gameId).notifier)
        .openLinkedRound(round, game);
  }

  // A game another screen kept loaded is already here on the first build —
  // where no provider may change — so it is weighed once the frame is done.
  useEffect(() {
    isSettled.value = false;

    final game = ref.read(gameStateFeedProvider(gameId)).value;

    if (round == null || game == null) return null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) open(game);
    });

    return null;
  }, [gameId, round]);

  if (round == null) return;

  // Held while the page waits for the game and once it is over: nothing else
  // watches the cursor until the analysis is drawn, and an auto-disposed one
  // would forget the round. A rematch that puts the board back in play lets
  // it go, so the analysis opens on the round that ends next, as it always
  // did.
  final isHeld = ref.watch(
    gameStateFeedProvider(gameId).select(
      (feed) => switch (feed.value) {
        null => true,
        final game => game.status?.isFinished ?? false,
      },
    ),
  );

  if (isHeld) ref.listen(analysisCursorProvider(gameId), (_, _) {});

  // The usual case: the state arrives after the page opened, and the round is
  // in place before the page rebuilds with it.
  ref.listen(gameStateFeedProvider(gameId), (_, next) {
    if (next.value case final game?) open(game);
  });
}

/// The info bar plus the notices that sit under it: this player's own "back
/// online" note, the opponent-offline strip, and in a Full game the two sides
/// of a capture lapse — this player's red "Restore your screen sharing" with
/// Share again, and the opponent's "Your opponent's recording stopped". One
/// child so each notice can supply its own spacing — sitting in the tier's
/// `Column` they would leave a gap while hidden.
class _InfoBarSection extends StatelessWidget {
  const _InfoBarSection({required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        InfoBarBlock(gameId: _gameId),
        ConnectionRestoredBanner(gameId: _gameId),
        OpponentBackBanner(gameId: _gameId),
        OpponentOfflineBanner(gameId: _gameId),
        CaptureLapseBanner(gameId: _gameId),
        OpponentCaptureBanner(gameId: _gameId),
      ],
    );
  }
}

/// The board with its pre-game / result overlay — shared by every tier — and,
/// in crazyhouse, a hand at each edge: outside the overlay, which covers the
/// board alone.
class _Board extends StatelessWidget {
  const _Board({required this._gameId, this._isEvalBarUnder = false});

  final String _gameId;

  /// Whether a finished game's evaluation bar runs under the board — a
  /// phone's, so the board is as wide as the strips around it (EG-806).
  final bool _isEvalBarUnder;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        BoardPocket(gameId: _gameId, edge: .top),
        Stack(
          children: [
            BoardBlock(gameId: _gameId, isEvalBarUnder: _isEvalBarUnder),
            // The edge nearest the player to move, while the game is live.
            Positioned.fill(child: BoardTurnGlow(gameId: _gameId)),
            // Under the overlay: a waiting room or a result covers it.
            FirstMoveCall(gameId: _gameId),
            Positioned.fill(child: _BoardOverlay(gameId: _gameId)),
          ],
        ),
        BoardPocket(gameId: _gameId, edge: .bottom),
        // A first move's countdown, under the board. Whose move it is is
        // said by the players' strips themselves (EG-809).
        TurnBanner(gameId: _gameId),
      ],
    );
  }
}

/// The single, centered spinner shown while the game's first state is still in
/// flight — replacing the full board skeleton so an unknown game id can't flash
/// an empty table on its way to /404.
/// Shown when the game state cannot be loaded at all — as opposed to being
/// slow. Offers a retry rather than an explanation, because the causes (a
/// dropped socket, a payload this build cannot decode) are not things the
/// person can act on differently.
/// The board with a player at each end of it.
///
/// The side at the bottom is the one the board is oriented for, so a flip takes
/// the seats with it — otherwise the clock under the board would belong to the
/// pieces at the top of it.
class _BoardSeats extends ConsumerWidget {
  const _BoardSeats({required this._gameId, this._isEvalBarUnder = false});

  final String _gameId;
  final bool _isEvalBarUnder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seats = seatsFor(
      // The round on the board, which after the game is the one the analysis
      // cursor sits on rather than the live one (EG-569).
      own: ref.watch(boardGameStateProvider(_gameId))?.ownSide,
      isFlipped: ref.watch(boardFlippedProvider(_gameId)),
    );

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        BoardPlayerStrip(gameId: _gameId, side: seats.top, hasScoreChip: true),
        _Board(gameId: _gameId, isEvalBarUnder: _isEvalBarUnder),
        BoardPlayerStrip(gameId: _gameId, side: seats.bottom),
      ],
    );
  }
}

/// The board on a laptop or a desktop, narrowed until the top of the page —
/// the info bar with the clocks, then the board with its hands and the turn
/// banner — fits the window, so nothing a player needs is below the fold. It
/// never gets narrower than [GamePage._minFittedBoardWidth]: below that the
/// rest scrolls, as it always did.
///
/// The column's height grows with its width — the board one for one, each
/// crazyhouse hand by a tenth, everything else not at all — so one measured
/// layout gives the width that fits, and the next measure agrees with it.
class _FittedBoard extends HookConsumerWidget {
  const _FittedBoard({
    required this._gameId,
    required this._viewportHeight,
    required this._infoHeight,
    this._isSeated = false,
  });

  final String _gameId;

  /// Whether the players sit around the board (the split layout). Their
  /// strips do not grow with the board, so the one measure counts them in
  /// the fixed part and the board leaves them room.
  final bool _isSeated;

  /// The height the page scrolls in.
  final double _viewportHeight;

  /// The info bar's height, as last laid out.
  final ValueListenable<double> _infoHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infoHeight = useValueListenable(_infoHeight);
    final measured = useState<Size?>(null);
    final isCrazyhouse = ref.watch(
      gameStateFeedProvider(
        _gameId,
      ).select((feed) => feed.value?.lobbyGame?.variant == .crazyHouse),
    );

    // A hand is a slot of [pocketSlotScale] squares, an eighth of the board
    // each, over padding that does not grow.
    final heightPerWidth = isCrazyhouse ? 1 + 2 * pocketSlotScale / 8 : 1.0;

    // The window less the page's top, the info bar and the gap under it, and
    // as much again under the turn banner.
    final budget =
        _viewportHeight - AppSpacing.page - infoHeight - 2 * AppSpacing.gap;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = _fittedWidth(
          available: constraints.maxWidth,
          budget: budget,
          measured: measured.value,
          heightPerWidth: heightPerWidth,
        );

        return Align(
          alignment: .topCenter,
          child: SizedBox(
            width: width,
            child: _SizeReporter(
              onSize: (size) => measured.value = size,
              // Inside the measure, so the card's padding counts in the
              // part of the column that does not grow with the board.
              child: _BoardCard(
                child: _isSeated
                    ? _BoardSeats(gameId: _gameId)
                    : _Board(gameId: _gameId),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The board, and the players around it where they sit there, on a panel of
/// their own between the header and the side column — the three used to run
/// together into one navy surface (EG-799). The same surface and hairline as
/// the side column's cards, so the page reads as three cards.
class _BoardCard extends StatelessWidget {
  const _BoardCard({super.key, required this._child, this._padding = 8});

  /// How far in from the card's edge the board starts: the padding and the
  /// hairline around it.
  static const double inset = 8 + 1;

  final Widget _child;

  /// The one inset every side of the card's content keeps.
  final double _padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: AppRadii.brMd,
      ),
      child: _child,
    );
  }
}

/// The width at which a board column, [measured] at one width, is [budget]
/// tall — its height growing [heightPerWidth] times as fast as its width. No
/// wider than [available], and no narrower than the floor unless [available]
/// is; [available] itself until the column has been measured.
double _fittedWidth({
  required double available,
  required double budget,
  required Size? measured,
  required double heightPerWidth,
}) {
  if (measured == null) return available;

  final fixed = measured.height - heightPerWidth * measured.width;
  final floor = math.min(
    GamePage._minFittedBoardWidth + 2 * _BoardCard.inset,
    available,
  );

  return ((budget - fixed) / heightPerWidth).clamp(floor, available).toDouble();
}

/// Hands its child's size on after every layout that changes it — for a size
/// another widget is laid out from. Layout cannot change state, so the size
/// arrives once the frame is done, and only while the child is still there.
class _SizeReporter extends SingleChildRenderObjectWidget {
  const _SizeReporter({required this._onSize, required super.child});

  final ValueChanged<Size> _onSize;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSizeReporter(_onSize);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSizeReporter renderObject,
  ) {
    renderObject.onSize = _onSize;
  }
}

class _RenderSizeReporter extends RenderProxyBox {
  _RenderSizeReporter(this.onSize);

  ValueChanged<Size> onSize;
  Size? _reported;

  @override
  void performLayout() {
    super.performLayout();

    if (size == _reported) return;

    final reported = _reported = size;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached) onSize(reported);
    });
  }
}

class _GameUnavailable extends StatelessWidget {
  const _GameUnavailable({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: .min,
        children: [
          Text(context.t.game.unavailable, style: AppText.bodyDim),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: Text(context.t.game.retry)),
        ],
      ),
    );
  }
}

class _GameLoading extends StatelessWidget {
  const _GameLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: 34,
        height: 34,
        child: CircularProgressIndicator(strokeWidth: 3, color: Palette.yellow),
      ),
    );
  }
}

class _DesktopLayout extends HookWidget {
  const _DesktopLayout({
    required this.gameId,
    required this.isWaiting,
    required this.isWaitingRoom,
    required this.isFinished,
    required this.viewportHeight,
  });

  final String gameId;
  final bool isWaiting;
  final bool isWaitingRoom;
  final bool isFinished;
  final double viewportHeight;

  @override
  Widget build(BuildContext context) {
    final infoHeight = useValueNotifier<double>(0);

    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.gap,
      children: [
        _SizeReporter(
          onSize: (size) => infoHeight.value = size.height,
          child: _InfoBarSection(gameId: gameId),
        ),
        Row(
          crossAxisAlignment: .start,
          spacing: AppSpacing.gap,
          children: [
            SizedBox(
              width: GamePage._leftColumnWidth,
              child: Column(
                spacing: AppSpacing.gap,
                children: [
                  VideoBlock(gameId: gameId),
                  if (isWaitingRoom)
                    WaitingRoomBlock(gameId: gameId)
                  else
                    SpectatorsBlock(gameId: gameId),
                ],
              ),
            ),
            Expanded(
              child: _FittedBoard(
                gameId: gameId,
                viewportHeight: viewportHeight,
                infoHeight: infoHeight,
              ),
            ),
            SizedBox(
              width: GamePage._rightColumnWidth,
              child: Column(
                spacing: AppSpacing.gap,
                children: [
                  if (isFinished)
                    AnalysisBlock(gameId: gameId)
                  else ...[
                    if (!isWaiting) HistoryBlock(gameId: gameId),
                    ChatBlock(gameId: gameId),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TabletLayout extends HookConsumerWidget {
  const _TabletLayout({
    required this.gameId,
    required this.isWaiting,
    required this.isWaitingRoom,
    required this.isFinished,
    required this.viewportHeight,
  });

  final String gameId;
  final bool isWaiting;
  final bool isWaitingRoom;
  final bool isFinished;
  final double viewportHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infoHeight = useValueNotifier<double>(0);

    final isSplit =
        resolveCompactLayout(ref.watch(gameLayoutControllerProvider)) == .split;

    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.gap,
      children: [
        _SizeReporter(
          onSize: (size) => infoHeight.value = size.height,
          child: _InfoBarSection(gameId: gameId),
        ),
        Row(
          crossAxisAlignment: .start,
          spacing: AppSpacing.gap,
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: GamePage._tabletBoardMax,
                  ),
                  child: _FittedBoard(
                    gameId: gameId,
                    viewportHeight: viewportHeight,
                    infoHeight: infoHeight,
                    isSeated: isSplit,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: GamePage._railWidth,
              // No standalone video panel here — in the compact tiers the camera
              // tiles live inside the info bar (the mockup's MGameHeader); the
              // desktop-only VideoBlock stays on the desktop tier.
              child: Column(
                spacing: AppSpacing.gap,
                children: [
                  if (isFinished) AnalysisBlock(gameId: gameId),
                  ChatBlock(gameId: gameId),
                  if (!isWaiting && !isFinished)
                    MovesCollapsible(gameId: gameId),
                  if (isWaitingRoom)
                    WaitingRoomBlock(gameId: gameId)
                  else if (!isFinished)
                    SpectatorsBlock(gameId: gameId),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

enum _MobileTab {
  game,
  chat;

  /// The section a `?tab=` names. `analysis` is the board's own tab once the
  /// game is over — it holds the analysis and says so — and anything this
  /// client does not know opens on the board, as a plain link does.
  static _MobileTab fromQuery(String? tab) => switch (tab) {
    'chat' => chat,
    _ => game,
  };
}

/// The phone tier: one section at a time (board vs chat), chosen from a pinned
/// bottom tab bar — the mockup's `.mtabs`. The standalone video panel is gone;
/// the camera tiles live inside the info bar (the mockup's MGameHeader).
class _MobileLayout extends HookConsumerWidget {
  const _MobileLayout({
    required this.gameId,
    required this.initialTab,
    required this.isWaiting,
    required this.isWaitingRoom,
    required this.isFinished,
  });

  /// The one inset of the finished game's board card: the strips, the board
  /// and the bar under it share both edges (EG-806).
  static const double _boardCardPadding = 10;

  /// Between the board card and the review card under it.
  static const double _reviewGap = 18;

  final String gameId;

  /// Where the page opens; the bar moves freely from there.
  final _MobileTab initialTab;
  final bool isWaiting;
  final bool isWaitingRoom;
  final bool isFinished;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = useState(initialTab);
    final scroll = useScrollController();

    // How far down the page the board ends, for the small board to take over
    // once it has scrolled away.
    final boardBottom = useValueNotifier<double>(0);

    final isSplit =
        resolveCompactLayout(ref.watch(gameLayoutControllerProvider)) == .split;

    final board = isSplit
        ? _BoardSeats(gameId: gameId, isEvalBarUnder: isFinished)
        : _Board(gameId: gameId, isEvalBarUnder: isFinished);

    final section = switch ((isFinished, tab.value)) {
      // Over: the board on a card of its own, then the review on another —
      // the review or the chat, switched right above it (EG-806).
      (true, final active) => Column(
        crossAxisAlignment: .stretch,
        children: [
          _SizeReporter(
            onSize: (size) => boardBottom.value = size.height,
            child: Column(
              crossAxisAlignment: .stretch,
              mainAxisSize: .min,
              spacing: AppSpacing.gap,
              children: [
                _InfoBarSection(gameId: gameId),
                _BoardCard(
                  key: E2eKeys.gameBoardSection,
                  padding: _boardCardPadding,
                  child: board,
                ),
              ],
            ),
          ),
          const SizedBox(height: _reviewGap),
          _ReviewCard(
            gameId: gameId,
            active: active,
            onChanged: (value) => tab.value = value,
          ),
        ],
      ),
      // The mockup keeps the moves with the board — a player should not have
      // to open the chat tab to see the game or to resign.
      (false, _MobileTab.game) => Column(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.gap,
        children: [
          _InfoBarSection(gameId: gameId),
          // Split: the players hug the board, opponent over, you under, each
          // with their own clock, and the bar drops its player rows so nobody
          // is drawn twice. Stacked: they sit in the bar instead.
          board,
          MoveBarBlock(gameId: gameId),
          if (isWaitingRoom)
            WaitingRoomBlock(gameId: gameId)
          else
            SpectatorsBlock(gameId: gameId),
        ],
      ),
      (false, _MobileTab.chat) => ChatBlock(gameId: gameId),
    };

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              SingleChildScrollView(
                controller: scroll,
                child: _MobileColumn(child: section),
              ),
              if (isFinished && tab.value == _MobileTab.game)
                _StickyReviewBoard(
                  gameId: gameId,
                  scroll: scroll,
                  boardBottom: boardBottom,
                ),
            ],
          ),
        ),
        _MobileTabBar(
          active: tab.value,
          isFinished: isFinished,
          onChanged: (value) => tab.value = value,
        ),
      ],
    );
  }
}

/// The phone's column: centred, capped and inset like the rest of the page.
class _MobileColumn extends StatelessWidget {
  const _MobileColumn({required this._child, this._top = AppSpacing.page});

  final Widget _child;
  final double _top;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: GamePage._mobileMaxWidth),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            GamePage._mobilePadding,
            _top,
            GamePage._mobilePadding,
            AppSpacing.page,
          ),
          child: _child,
        ),
      ),
    );
  }
}

/// A finished game's review on a phone (EG-806): a card of its own under the
/// board, with the switch between the review and the chat right above what
/// it shows. The same choice as the bottom bar's, so the two always agree.
class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this._gameId,
    required this._active,
    required this._onChanged,
  });

  final String _gameId;
  final _MobileTab _active;
  final ValueChanged<_MobileTab> _onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: E2eKeys.gameReviewCard,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Palette.navy1,
        border: Border.all(color: Palette.lineStrong),
        borderRadius: AppRadii.brMd,
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          _ReviewSwitch(active: _active, onChanged: _onChanged),
          switch (_active) {
            // The page scrolls the review, under the small board.
            _MobileTab.game => AnalysisBlock(
              gameId: _gameId,
              listMaxHeight: null,
            ),
            _MobileTab.chat => ChatBlock(gameId: _gameId),
          },
        ],
      ),
    );
  }
}

/// Review · Chat, as two halves of one control.
class _ReviewSwitch extends StatelessWidget {
  const _ReviewSwitch({required this._active, required this._onChanged});

  final _MobileTab _active;
  final ValueChanged<_MobileTab> _onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: AppRadii.brMd,
      ),
      child: Row(
        spacing: 3,
        children: [
          for (final (tab, slug, label) in [
            (_MobileTab.game, 'review', context.t.analysis.review),
            (_MobileTab.chat, 'chat', context.t.game.tabs.chat),
          ])
            Expanded(
              child: _ReviewSwitchButton(
                key: E2eKeys.gameReviewTab(slug),
                label: label,
                isSelected: _active == tab,
                onTap: () => _onChanged(tab),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReviewSwitchButton extends StatelessWidget {
  const _ReviewSwitchButton({
    super.key,
    required this._label,
    required this._isSelected,
    required this._onTap,
  });

  final String _label;
  final bool _isSelected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: _isSelected,
      child: Material(
        color: _isSelected ? Palette.yellow : Colors.transparent,
        borderRadius: AppRadii.brSm,
        child: InkWell(
          onTap: _onTap,
          borderRadius: AppRadii.brSm,
          child: SizedBox(
            height: 32,
            child: Center(
              child: Text(
                _label,
                maxLines: 1,
                overflow: .ellipsis,
                style: AppText.captionStrong.copyWith(
                  color: _isSelected ? Palette.onPrimary : Palette.inkDim,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The small board at the top of the screen while the review is scrolled
/// past the big one (EG-806). Listens to the scroll itself, so the page is
/// not rebuilt on every pixel of it.
class _StickyReviewBoard extends HookWidget {
  const _StickyReviewBoard({
    required this._gameId,
    required this._scroll,
    required this._boardBottom,
  });

  /// How much of the big board may still show before the small one comes.
  static const double _overlap = 48;

  final String _gameId;
  final ScrollController _scroll;

  /// How far down the page the big board ends, as last laid out.
  final ValueListenable<double> _boardBottom;

  @override
  Widget build(BuildContext context) {
    useListenable(_scroll);

    final boardBottom = useValueListenable(_boardBottom);

    final isShown =
        _scroll.hasClients &&
        boardBottom > 0 &&
        _scroll.offset > AppSpacing.page + boardBottom - _overlap;

    if (!isShown) return const SizedBox.shrink();

    return PositionedDirectional(
      top: 0,
      start: 0,
      end: 0,
      child: _MobileColumn(
        top: 0,
        child: ReviewStickyBoard(
          gameId: _gameId,
          onBackToBoard: () => _scroll.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          ),
        ),
      ),
    );
  }
}

class _MobileTabBar extends StatelessWidget {
  const _MobileTabBar({
    required this.active,
    required this.isFinished,
    required this.onChanged,
  });

  final _MobileTab active;

  /// Once the game is over the tab holds the analysis, and says so.
  final bool isFinished;

  final ValueChanged<_MobileTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.tabs;

    return Container(
      decoration: const BoxDecoration(
        color: Palette.navy1,
        border: Border(top: BorderSide(color: Palette.lineStrong)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: _MobileTabButton(
                  icon: Icons.grid_view_rounded,
                  label: isFinished ? l10n.analysis : l10n.game,
                  isSelected: active == _MobileTab.game,
                  onTap: () => onChanged(_MobileTab.game),
                ),
              ),
              Expanded(
                child: _MobileTabButton(
                  icon: Icons.chat_bubble_outline,
                  label: l10n.chat,
                  isSelected: active == _MobileTab.chat,
                  onTap: () => onChanged(_MobileTab.chat),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileTabButton extends StatelessWidget {
  const _MobileTabButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? Palette.yellow : Palette.inkFaint;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.brSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: .min,
          spacing: 3,
          children: [
            Icon(icon, size: 24, color: color),
            Text(
              label,
              style: AppText.label.copyWith(
                fontSize: 11,
                letterSpacing: 0,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Board-bound scrims: the pre-game "waiting for opponent" cover, the
/// connection-lost cover while this player's realtime session is down, and the
/// draw offer waiting on an answer. The
/// game-over result is a page-level modal ([_ResultOverlay]), not a board
/// overlay, so it can dim the whole page rather than just the board.
class _BoardOverlay extends ConsumerWidget {
  const _BoardOverlay({required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;
    final status = gameState?.status;

    if (gameState != null && gameState.isClosedTable) {
      return _ClosedTableOverlay(isOwnTable: !gameState.isSpectator);
    }

    if (status == GameStatus.waitingForOpponent) {
      return const _WaitingOverlay();
    }

    final isOnline = ref.watch(gameConnectionProvider(_gameId)).isOnline;

    // Only a player in a running game is on a deadline; a spectator losing
    // their connection has nothing at stake.
    final isAtRisk =
        gameState != null &&
        !gameState.isSpectator &&
        !_isFinished(status) &&
        status != null;

    if (!isOnline && isAtRisk) {
      return ConnectionLostOverlay(gameId: _gameId, gameState: gameState);
    }

    // A draw offer is the one decision the game stops for, so it covers the
    // board rather than waiting to be noticed in the move card's footer. Not
    // for spectators: it is not their offer to answer.
    if (status == .drawOffered && gameState != null && !gameState.isSpectator) {
      final authUser = ref.watch(currentUserProvider).value;

      // Until the signed-in user resolves there is no telling whose offer this
      // is, and guessing wrong hands the sender an Accept button for their own
      // offer — which the server rejects as OFFER_SENT_TO_SELF.
      if (authUser == null) {
        return const SizedBox.shrink();
      }

      return DrawOfferOverlay(
        gameId: _gameId,
        gameState: gameState,
        meIsOfferer: gameState.offerNickname == authUser.nickname,
      );
    }

    return const SizedBox.shrink();
  }
}

/// The page-level game-over modal: dims and blurs the whole page (top bar
/// excluded — it lives above the page) behind the centered result card. Shown
/// until dismissed, after which the inline analysis underneath is revealed.
class _ResultOverlay extends ConsumerWidget {
  const _ResultOverlay({required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(currentUserProvider).value;
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;

    if (gameState == null || !_isFinished(gameState.status)) {
      return const SizedBox.shrink();
    }

    if (ref.watch(resultPopupDismissedProvider(_gameId))) {
      return const SizedBox.shrink();
    }

    final meIsOfferer =
        authUser != null && gameState.offerNickname == authUser.nickname;

    // Opaque barrier — absorbs pointer events so the page behind the modal
    // can't be interacted with until the popup is dismissed.
    return GestureDetector(
      behavior: .opaque,
      child: ResultPopup(
        gameId: _gameId,
        gameState: gameState,
        meIsOfferer: meIsOfferer,
        onDismiss: () =>
            ref.read(resultPopupDismissedProvider(_gameId).notifier).dismiss(),
      ),
    );
  }
}

/// The pre-game board scrim: a dimmed, blurred cover over the locked board with
/// a spinner and a short note that play begins once both players are ready.
/// Mirrors the "Waiting for opponent to join…" overlay in the mockup.
/// The cover of a table the server closed before anybody joined (EG-780), in
/// place of the waiting cover it would otherwise keep: the snapshot still says
/// the game waits for an opponent who can no longer come.
///
/// Its creator is told why — they were away, which is the one thing that
/// closes a table they did not cancel themselves; a visitor only that it is
/// closed.
class _ClosedTableOverlay extends StatelessWidget {
  const _ClosedTableOverlay({required this.isOwnTable});

  final bool isOwnTable;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.boardClosed;

    return ClipRRect(
      borderRadius: AppRadii.brLg,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.all(24),
          color: Palette.overlayScrim,
          child: Column(
            mainAxisSize: .min,
            spacing: 12,
            children: [
              const Icon(
                Icons.event_busy_outlined,
                size: 34,
                color: Palette.inkDim,
              ),
              Text(
                isOwnTable ? l10n.awayTitle : l10n.title,
                textAlign: .center,
                style: AppText.display.copyWith(fontSize: 22),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  isOwnTable ? l10n.awaySubtitle : l10n.subtitle,
                  textAlign: .center,
                  style: AppText.caption.copyWith(
                    color: Palette.inkDim,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WaitingOverlay extends StatelessWidget {
  const _WaitingOverlay();

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.boardWaiting;

    return ClipRRect(
      borderRadius: AppRadii.brLg,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.all(24),
          color: Palette.overlayScrim,
          child: Column(
            mainAxisSize: .min,
            spacing: 12,
            children: [
              const SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Palette.yellow,
                ),
              ),
              Text(
                l10n.title,
                textAlign: .center,
                style: AppText.display.copyWith(fontSize: 22),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  l10n.subtitle,
                  textAlign: .center,
                  style: AppText.caption.copyWith(
                    color: Palette.inkDim,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

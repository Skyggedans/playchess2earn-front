import 'dart:async';
import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/core/widgets/green_dot.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/presentation/dialogs/lobby_filter_dialog.dart';
import 'package:playchess2earn/src/features/lobby/presentation/dialogs/recorded_join_dialog.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/boost_quote.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_rating_band.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_flash.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_panel.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_empty_state.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_rating_closed.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_skeleton.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_game_card.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/outgoing_challenges.dart';
import 'package:playchess2earn/src/features/players/integration/providers.dart';
import 'package:playchess2earn/src/features/players/integration/widgets.dart';
import 'package:playchess2earn/src/features/recording/integration/capture_adapter.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';

/// One chip in the row above the board — a single question, asked of the server.
///
/// A chip used to sieve the sixteen rows already on screen, so "Bullet" hid
/// fifteen of them while the header went on counting forty-five, and page two
/// held bullet games the chip had promised to show.
sealed class _Chip {
  const _Chip();

  /// The filter this chip stands for, folded onto whatever else is set.
  LobbyFilter applyTo(LobbyFilter filter);

  /// Whether [filter] is currently asking this chip's question.
  bool isOnIn(LobbyFilter filter);

  String label(BuildContext context);

  /// The mark for the thing this chip filters (`design/mode-icons.jsx:87-102`),
  /// tinted like the label beside it. Null where the app has no asset for it.
  Widget? icon(Color color);
}

class _AllChip extends _Chip {
  const _AllChip();

  @override
  LobbyFilter applyTo(LobbyFilter filter) =>
      filter.copyWith(variant: null, speed: null);

  @override
  bool isOnIn(LobbyFilter filter) =>
      filter.variant == null && filter.speed == null;

  @override
  String label(BuildContext context) => context.t.lobby.board.filterAll;

  // The mockup's "All" glyph is a four-square grid — the same mark the lobby
  // used to draw for every mode.
  @override
  Widget? icon(Color color) =>
      Icon(Icons.grid_view_rounded, size: 15, color: color);
}

class _VariantChip extends _Chip {
  const _VariantChip(this.variant);

  final GameVariant variant;

  @override
  LobbyFilter applyTo(LobbyFilter filter) =>
      filter.copyWith(variant: variant, speed: null);

  @override
  bool isOnIn(LobbyFilter filter) => filter.variant == variant;

  @override
  String label(BuildContext context) => variant.label(context);

  @override
  Widget? icon(Color color) =>
      GameVariantIcon(variant: variant, size: 15, color: color);
}

class _SpeedChip extends _Chip {
  const _SpeedChip(this.speed);

  final GameSpeedClass speed;

  @override
  LobbyFilter applyTo(LobbyFilter filter) =>
      filter.copyWith(speed: speed, variant: null);

  @override
  bool isOnIn(LobbyFilter filter) => filter.speed == speed;

  @override
  String label(BuildContext context) => speed.label(context);

  @override
  Widget? icon(Color color) {
    final glyph = speed.glyph;

    return glyph == null
        ? null
        : GameSpeedIcon(speed: glyph, size: 15, color: color);
  }
}

/// The chip row, in the mockup's order.
const _chips = <_Chip>[
  _AllChip(),
  _VariantChip(.classic),
  _VariantChip(.crazyHouse),
  _VariantChip(.chess960),
  _SpeedChip(.bullet),
  _SpeedChip(.blitz),
  _SpeedChip(.rapid),
];

/// The hero of the home page: the live games list (real lobby data) with a
/// your-position strip, mode filters, pagination, Join and the priority-boost
/// auction.
/// How long the lobby waits after its list changed before it asks for the
/// counts again — long enough that a burst of frames costs one request.
const _statsRefreshDelay = Duration(seconds: 1);

class LobbyBoard extends HookConsumerWidget {
  const LobbyBoard({
    super.key,
    required this._balance,
    required this._onAddFunds,
    this._onRetryBalance,
    this._onCreateGame,
  });

  /// Null until the wallet has answered.
  final double? _balance;
  final ValueChanged<double?> _onAddFunds;

  /// Reads the balance again; non-null only when the last read failed.
  final VoidCallback? _onRetryBalance;

  /// Takes the viewer to the create-game form beside the board. Offered by the
  /// empty waiting list, whose whole message is "post one".
  final VoidCallback? _onCreateGame;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boostingId = useState<String?>(null);
    final filter = ref.watch(lobbyFilterSelectionProvider);

    // Which row just moved, and so is still glowing. Cleared by a real Timer so
    // that leaving the page mid-flash cancels it rather than writing to a
    // disposed notifier.
    final flashedId = useState<String?>(null);

    useEffect(() {
      if (flashedId.value == null) return null;

      final timer = Timer(const Duration(milliseconds: 1200), () {
        flashedId.value = null;
      });

      return timer.cancel;
    }, [flashedId.value]);

    final lobbyAsync = ref.watch(lobbyProvider);

    // The live strip's "N in lobby" is the players stats read, which on its
    // own comes round once a minute: a game arriving live sat on the list
    // under a count that still said it was not there (EG-826). A change to the
    // list asks again, once the burst it came in has passed.
    final statsRefresh = useRef<Timer?>(null);

    useEffect(
      () =>
          () => statsRefresh.value?.cancel(),
      const [],
    );

    ref.listen(lobbyProvider, (previous, next) {
      if (previous?.value == null || next.value == null) return;

      statsRefresh.value?.cancel();
      statsRefresh.value = Timer(
        _statsRefreshDelay,
        () => ref.invalidate(playersStatsProvider),
      );
    });

    // Watched here, above `when`: read inside the `data:` branch these would be
    // dropped on every loading or error rebuild, and they share a cancel token
    // with the board's own read.
    final topRowsAsync = ref.watch(lobbyTopRowsProvider);
    final myGameAsync = ref.watch(myWaitingGameProvider);
    final myNick = ref.watch(currentUserProvider).value?.nickname;
    // GR-PRES-19: a board seats only a rating inside the range its creator
    // set, so the rows outside the viewer's are shown closed, not joinable.
    final myRating = ref.watch(currentUserProvider).value?.rating;
    // A ticking clock, not a build-time snapshot: read once per build, the
    // Awaiting column froze between realtime frames — which for a lobby nobody
    // is joining is minutes at a time.
    final now = useNow();

    // The one lobby event that moves the player off the page: their own game
    // being taken. Creating a game leaves them here, and the clock the accept
    // starts does not wait for them to find the board (see [myGameStarted]).
    ref.listen(myGameStartedProvider, (_, next) {
      final id = next.value;

      if (id == null || !context.mounted) return;

      context.go('/$id');
    });

    // Join's busy flag. A Rec row asks for its capture in the press, and the
    // browser's picker stays open for as long as the player takes.
    final isJoining = useRef(false);

    /// Takes the seat at [row]. A Rec row asks for the screen, the camera and
    /// the microphone in the press itself, before the accept — the screen
    /// picker needs the click's user activation — and declares what the
    /// browser can share. A source the browser refused makes no call and
    /// leaves the row where it was; a player who already holds a recorded
    /// table is told so in its own words.
    Future<void> join(LobbyRow row) async {
      // A guest browses the lobby freely, but taking a game seats them at a
      // board under an account: sign-in first, which returns them here.
      //
      // The session answers this, not the user object. `currentUser` waits for
      // the token and then fetches `/user/@me`, so for the moments after a
      // login lands it is on its first fetch with the signed-out null still as
      // its value — and a press in that window used to send the player back to
      // the form they had just filled in, with the seat untaken, while the
      // server already held an authenticated socket for them (EG-682). The
      // token is there the moment the login stores it, and reading it costs no
      // await, which the grant below cannot afford.
      if (ref.read(sessionAccessTokenProvider) == null) {
        SignInRoute(from: const HomeRoute().location).go(context);

        return;
      }

      if (isJoining.value) return;

      // Busy from the press, before the grant is asked for: a second press
      // while the picker is open must neither ask again nor be refused as a
      // second table.
      isJoining.value = true;

      try {
        // A recorded game is explained before the browser asks for anything
        // (EG-730). Not for a player who already holds a Full table: they are
        // refused below without a prompt, and a sheet to agree to first would
        // only delay the refusal.
        if (row.rec && ref.read(captureGrantProvider) == null) {
          final isAgreed = await showRecordedJoinDialog(context);

          if (!isAgreed || !context.mounted) return;
        }

        // Nothing else is awaited before this: the screen is asked for in a
        // click's user activation — the row's own for an Off game's accept,
        // the sheet's confirming press for a recorded one.
        final seating = await ref
            .read(captureGrantProvider.notifier)
            .seat(
              isRecordable: row.rec,
              // Read inside the call, once the grant is in: the browser's
              // prompts can outlast this board and its controller.
              call: (screenCapable) => ref
                  .read(lobbyControllerProvider.notifier)
                  .acceptGame(row.id, screenCapable: screenCapable),
              seatOf: (_) => .seated(row.id),
            );

        if (!context.mounted) return;

        switch (seating) {
          case CaptureSeatRefused(:final refusal):
            AppSnack.of(context).error(captureRefusalText(context, refusal));
          case CaptureSeated():
            context.go('/${row.id}');
        }
      } catch (error) {
        if (context.mounted) {
          AppSnack.of(context).error(
            fullTableHeldText(context, error) ??
                // A press that got through anyway: a page loaded before a
                // rating moved (GR-PRES-19).
                (apiErrorCodeOf(error) == 'RATING_OUT_OF_RANGE'
                    ? context.t.lobby.board.joinRatingClosed
                    : context.t.lobby.board.joinError),
          );
        }
      } finally {
        if (context.mounted) isJoining.value = false;
      }
    }

    /// [total] is the whole waiting list, which the confirmation counts the
    /// new place against (`design/home-lobby.jsx:203`).
    Future<void> confirmBoost(String id, double amount, int total) async {
      boostingId.value = null;

      try {
        final boosted = await ref
            .read(lobbyControllerProvider.notifier)
            .boost(id, amount);

        flashedId.value = id;

        if (context.mounted) {
          final position = boosted.position ?? 1;

          AppSnack.of(context).confirm(
            context.t.lobby.board.boostApplied(
              pos: position,
              // Never below the place itself: the count is the last read's,
              // and a lobby that grew since would otherwise say "#46 of 45".
              total: max(total, position),
            ),
          );
        }
      } catch (_) {
        if (context.mounted) {
          AppSnack.of(context).error(context.t.lobby.board.boostError);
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

          // The real top three, priced from their own unfiltered read. The
          // page cannot answer this: a boost aims at global #1 and #3, and this
          // page is one filtered slice that may hold neither.
          //
          // Positions come from the index, not the server. `findPosition` ranks
          // by commission with no tiebreaker, so in a lobby where nobody has
          // bid the three rows it returns need not carry the numbers 1, 2, 3 —
          // but page zero of a commission-ordered read *is* those places.
          final topRows = (topRowsAsync.value?.page.content ?? const <Game>[])
              .indexed
              .map(
                (entry) => lobbyRowFrom(
                  entry.$2,
                  myNick,
                  now,
                  fallbackPosition: entry.$1 + 1,
                  rankedPosition: entry.$1 + 1,
                ),
              )
              .toList();

          // The whole waiting list, not the filtered slice: a row's position is
          // global, so pairing it with the page's total read "#20 of 6"
          // whenever a chip was on.
          final lobbyTotal = topRowsAsync.value?.page.totalElements ?? total;

          final closedByRating = {
            for (final game in page.content)
              game.id: ?ratingBandClosedTo(game, viewerRating: myRating),
          };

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

          // Everything on the page already answers the filter — the server
          // selected it — so there is nothing left to sieve here.
          final rows = allRows;

          // Your own game, wherever it sits. Derived from the page it used to
          // vanish the moment you paged past it — strip, rank and boost button
          // with it.
          final mine = (myGameAsync.value?.page.content ?? const <Game>[])
              .map(
                (game) => lobbyRowFrom(game, myNick, now, fallbackPosition: 1),
              )
              .where((row) => row.mine)
              .toList();

          // A player may hold several waiting games, each with its own stake
          // in escrow, so the panel belongs to the one whose button was
          // pressed rather than to "the player's game".
          //
          // The page is asked too: a game posted a moment ago reaches it over
          // the realtime frame before the own-games read has it, and the read
          // can come back empty outright. The row's Boost button was drawn
          // either way, and pressing it opened nothing.
          final boosted =
              mine.firstWhereOrNull((row) => row.id == boostingId.value) ??
              rows.firstWhereOrNull(
                (row) => row.mine && row.id == boostingId.value,
              );

          final controller = ref.read(lobbyControllerProvider.notifier);

          Future<void> clearFilter() =>
              controller.filterBy(const LobbyFilter());

          // The boosted row is on this page, so the panel can open under it.
          // When it is not — you are on page two, or a chip excludes it — the
          // panel goes under that game's strip instead, which is the other
          // thing that is always there. It used to have nowhere to render at
          // all, and the Boost button simply did nothing.
          final isBoostedOnPage = rows.any((row) => row.id == boostingId.value);

          void toggleBoost(String id) {
            boostingId.value = boostingId.value == id ? null : id;
          }

          final boostPanel = boosted == null
              ? null
              : BoostPanel(
                  quotes: boostQuotes(rows: topRows, mine: boosted),
                  position: boosted.position,
                  total: lobbyTotal,
                  sortLabel: _sortLabel(
                    context,
                    ref.watch(lobbySortingSelectionProvider),
                  ),
                  balance: _balance,
                  onRetryBalance: _onRetryBalance,
                  onClose: () => boostingId.value = null,
                  onConfirm: (amount) =>
                      confirmBoost(boosted.id, amount, lobbyTotal),
                  onAddFunds: _onAddFunds,
                );

          // The mockup's empty lobby is a different tree, not the same one with
          // an empty middle (`design/home-lobby.jsx:206-221`): no strip, no
          // chips, no pager, and a header that stops counting. Ours kept all
          // three, so a lobby with nothing in it drew a filter row over nothing
          // and a "Showing 0-0 of 0" pager beneath it.
          //
          // Only when no filter is on. Filtered to nothing is the viewer's own
          // doing and needs the chips to undo it — a state the mockup never
          // had.
          final isBare = filter.isEmpty && total == 0;

          return Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              _Header(total: total, isBare: isBare),
              // Above the viewer's own boards, and drawn even over a bare
              // lobby: a challenge waits on one person, not on the list.
              const OutgoingChallenges(),
              if (!isBare)
                for (final row in mine) ...[
                  _YourPositionStrip(
                    row: row,
                    total: lobbyTotal,
                    isBoostOpen: boostingId.value == row.id,
                    onToggleBoost: () => toggleBoost(row.id),
                    onOpen: () => context.go('/${row.id}'),
                  ),
                  if (boostingId.value == row.id && !isBoostedOnPage)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: boostPanel,
                    ),
                ],
              if (!isBare)
                _ChipRow(
                  filter: filter,
                  onSelect: (chip) => controller.filterBy(chip.applyTo(filter)),
                ),
              LayoutBuilder(
                builder: (context, c) {
                  final boost = isBoostedOnPage ? boostPanel : null;

                  final density = LobbyDensity.of(
                    area: c.maxWidth,
                    window: MediaQuery.sizeOf(context).width,
                  );

                  // Nobody waiting and no filter hiding them: say who is
                  // here instead (EG-733).
                  if (rows.isEmpty && filter.isEmpty) {
                    return _EmptyLobby(onCreateGame: _onCreateGame);
                  }

                  return LobbyRatingClosed(
                    labels: closedByRating,
                    child: density == .cards
                        ? _LobbyCardList(
                            rows: rows,
                            now: now,
                            flashedId: flashedId.value,
                            onJoin: join,
                            onBoost: toggleBoost,
                            boostingId: boostingId.value,
                            onClearFilter: filter.isEmpty ? null : clearFilter,
                            boostPanel: boost,
                          )
                        : LobbyTable(
                            rows: rows,
                            now: now,
                            flashedId: flashedId.value,
                            onJoin: join,
                            onBoost: toggleBoost,
                            boostingId: boostingId.value,
                            onClearFilter: filter.isEmpty ? null : clearFilter,
                            density: density,
                            boostPanel: boost,
                          ),
                  );
                },
              ),
              // One page is not a pager: "Showing 1-3 of 3" beside a lone "1"
              // button describes a choice nobody has.
              if (totalPages > 1)
                _Pager(
                  total: total,
                  pageNumber: pageNumber,
                  rowCount: rows.length,
                  totalPages: totalPages,
                  onGoTo: controller.goToPage,
                  onPrev: pageNumber > 0 ? controller.prevPage : null,
                  onNext: pageNumber < totalPages - 1
                      ? controller.nextPage
                      : null,
                ),
            ],
          );
        },
        loading: () => const LobbySkeleton(),
        error: (_, _) =>
            _LoadError(onRetry: () => ref.invalidate(lobbyControllerProvider)),
      ),
    );
  }
}

/// The empty waiting list, with the count of players online under it — the
/// same number the header's live strip says (EG-802).
class _EmptyLobby extends ConsumerWidget {
  const _EmptyLobby({required this._onCreateGame});

  final VoidCallback? _onCreateGame;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LobbyEmptyState(
      onClearFilter: null,
      onlineCount: ref.watch(playersStatsProvider).value?.online,
      onCreateGame: _onCreateGame,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this._total, this._isBare = false});

  final int _total;

  /// An empty lobby with no filter on it: the mockup drops the whole tools
  /// cluster here and stops counting, because there is nothing to sort, nothing
  /// to filter and no number worth saying.
  final bool _isBare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          // Below this the pill drops its "Sort:" prefix and keeps only the
          // glyph and the value. It used to disappear entirely, which left a
          // phone with no way to reorder the lobby at all — and the comment
          // here blamed a design rule that does not exist: `.lobby-sort` is not
          // hidden at any breakpoint in `design/homepage.css`.
          final isCompact = c.isNarrowerThan(480);

          final caption = _isBare
              ? context.t.lobby.board.liveUpdates
              : context.t.lobby.board.gamesWaiting(count: _total);

          // On a phone the caption leaves the title's row for a line of its
          // own: beside "Lobby" it had a third of the width and was cut to
          // "live games update in real ti…" (EG-826).
          final title = isCompact
              ? Row(
                  children: [
                    const GreenDot(),
                    const SizedBox(width: 12),
                    Text(context.t.lobby.title, style: AppText.h2),
                  ],
                )
              : Row(
                  children: [
                    const GreenDot(),
                    const SizedBox(width: 12),
                    Text(context.t.lobby.title, style: AppText.h2),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        caption,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption,
                      ),
                    ),
                  ],
                );

          // The live strip sits under the title rather than in its row: the
          // row already shares its width with the sort and the filter, and a
          // fourth cluster there would cut the games-waiting count short. It
          // starts where the word "Lobby" does, under the dot's gutter.
          final heading = Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              title,
              if (isCompact)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 20, top: 4),
                  child: Text(caption, maxLines: 2, style: AppText.caption),
                ),
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 20, top: 6),
                child: PlayersLiveCounts(isLinkingToBoard: true),
              ),
            ],
          );

          final tools = Row(
            mainAxisSize: .min,
            children: [
              _SortPill(isCompact: isCompact),
              const SizedBox(width: 8),
              const _FilterButton(),
            ],
          );

          // Nothing to sort and nothing to filter: the head is the title alone
          // at every width, not just the narrow one. Guarding only the stacked
          // branch left a desktop showing "Sort: Newest" and a filter gear over
          // an empty lobby — the exact thing the bare tree exists to stop.
          if (_isBare) {
            return heading;
          }

          // `.lobby-head` wraps at ≤860 and `.lobby-tools` then takes the whole
          // width — the header is the one row where the title and the controls
          // both need room, and squeezing them shrinks the count to an ellipsis.
          return AdaptiveArea(
            at: Breakpoints.tablet,
            narrow: (_) => Column(
              crossAxisAlignment: .stretch,
              children: [
                heading,
                const SizedBox(height: 10),
                Align(alignment: .centerStart, child: tools),
              ],
            ),
            wide: (_) => Row(
              children: [
                Expanded(child: heading),
                const SizedBox(width: 12),
                tools,
              ],
            ),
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
  const _SortPill({required this._isCompact});

  final bool _isCompact;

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
            child: _SortPillBody(selected: selected, isCompact: _isCompact),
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
  const _SortPillBody({required this.selected, required this.isCompact});

  final LobbySorting? selected;
  final bool isCompact;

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
          if (!isCompact)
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
    required this._onOpen,
  });

  final LobbyRow _row;
  final int _total;
  final bool _isBoostOpen;
  final VoidCallback _onToggleBoost;

  /// Opens the board of the game the strip is about. The mockup has no such
  /// button — in it a game is posted and watched from here, and that is all —
  /// but the player who posts one now stays in the lobby, so the way to their
  /// own board has to be somewhere. This is the only row that is always theirs.
  final VoidCallback _onOpen;

  @override
  Widget build(BuildContext context) {
    final info = _YourGameInfo(row: _row);

    final rank = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '#${_row.position}'),
          TextSpan(text: ' / $_total', style: AppText.caption),
        ],
      ),
      style: AppText.display.copyWith(fontSize: 20, color: Palette.yellow),
    );

    final openBoard = GhostButton(
      onPressed: _onOpen,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      child: Row(
        mainAxisSize: .min,
        mainAxisAlignment: .center,
        children: [
          const Icon(Icons.grid_view_rounded, size: 14),
          const SizedBox(width: 6),
          Text(context.t.lobby.board.openBoard, style: AppText.captionStrong),
        ],
      ),
    );

    final boost = BoostButton(isOpen: _isBoostOpen, onTap: _onToggleBoost);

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
          // `design/homepage.css:707-713`: on a phone the text and the rank
          // share the top line and Boost runs the full width beneath them.
          // The board button, which the mockup does not have, goes under it.
          if (c.isNarrowerThan(Breakpoints.phone)) {
            return Column(
              crossAxisAlignment: .stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: info),
                    const SizedBox(width: 12),
                    rank,
                  ],
                ),
                const SizedBox(height: 10),
                boost,
                const SizedBox(height: 8),
                openBoard,
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: 14),
              // A Wrap, not a Row: a strip that is about the player's own game
              // is the last place to drop one of these.
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: .center,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: rank,
                  ),
                  openBoard,
                  boost,
                ],
              ),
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
          glyph: GameVariantIcon(
            variant: _row.mode,
            size: 18,
            color: _row.mode.color,
          ),
          boxSize: 34,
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
                alignment: AlignmentDirectional.centerStart,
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
                // The number is the point: the strip used to say "waiting for
                // an opponent" with no duration at all, so the one place that
                // knows how long you have been waiting did not say.
                context.t.lobby.board.waitingFor(wait: fmtWait(_row.wait)),
                overflow: TextOverflow.ellipsis,
                style: AppText.captionFaint.copyWith(color: Palette.inkDim),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this._filter, required this._onSelect});

  final LobbyFilter _filter;
  final ValueChanged<_Chip> _onSelect;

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
          children: _chips.indexed
              .expand(
                (e) => [
                  if (e.$1 > 0) const SizedBox(width: 6),
                  AppFilterChip(
                    label: e.$2.label(context),
                    selected: e.$2.isOnIn(_filter),
                    icon: e.$2.icon(
                      e.$2.isOnIn(_filter) ? Palette.yellow : Palette.inkDim,
                    ),
                    onTap: () => _onSelect(e.$2),
                  ),
                ],
              )
              .toList(),
        ),
      ),
    );
  }
}

/// `.lobby-filter-btn` — the gear that opens the questions the chips cannot ask.
///
/// The badge counts what is on, so a viewer who set a stake or a time control
/// three screens ago can see that the lobby is narrowed without opening it.
class _FilterButton extends ConsumerWidget {
  const _FilterButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(lobbyFilterSelectionProvider);
    final active = filter.activeCount;

    return Tooltip(
      message: context.t.lobby.board.filterButton,
      child: InkWell(
        borderRadius: AppRadii.brMd,
        onTap: () => showLobbyFilterSheet(context, ref),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Palette.navy3,
            borderRadius: AppRadii.brMd,
            border: Border.all(
              color: active > 0 ? Palette.yellow : Palette.line,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.tune_rounded,
                size: 16,
                color: active > 0 ? Palette.yellow : Palette.inkDim,
              ),
              if (active > 0)
                PositionedDirectional(
                  end: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: const BoxDecoration(
                      color: Palette.yellow,
                      borderRadius: BorderRadius.all(Radius.circular(6)),
                    ),
                    child: Text('$active', style: AppText.badge),
                  ),
                ),
            ],
          ),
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
    required this._now,
    required this._flashedId,
    required this._onJoin,
    required this._onBoost,
    required this._boostingId,
    required this._onClearFilter,
    this._boostPanel,
  });

  final List<LobbyRow> _rows;
  final DateTime _now;
  final String? _flashedId;
  final ValueChanged<LobbyRow> _onJoin;
  final ValueChanged<String> _onBoost;

  /// The game whose boost panel is open, if any.
  final String? _boostingId;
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
                BoostFlash(
                  isActive: e.$2.id == _flashedId,
                  child: LobbyGameCard(
                    game: e.$2,
                    now: _now,
                    hasRisen: e.$2.id == _flashedId,
                    onJoin: _onJoin,
                    onBoost: _onBoost,
                    boostingId: _boostingId,
                  ),
                ),
                if (e.$2.id == _boostingId && _boostPanel != null)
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

/// How many numbered pages the pager will show at once.
const _pagerWindow = 3;

class _Pager extends StatelessWidget {
  const _Pager({
    required this._total,
    required this._pageNumber,
    required this._rowCount,
    required this._totalPages,
    required this._onGoTo,
    this._onPrev,
    this._onNext,
  });

  final int _total;
  final int _pageNumber;
  final int _rowCount;
  final int _totalPages;
  final ValueChanged<int> _onGoTo;
  final VoidCallback? _onPrev;
  final VoidCallback? _onNext;

  @override
  Widget build(BuildContext context) {
    // Both ends read the page, not the lobby: a page with no rows on it starts
    // nowhere, and "Showing 1–0 of 45" was the arithmetic saying so badly.
    final from = _rowCount == 0 ? 0 : _pageNumber * pageSize + 1;
    final to = _pageNumber * pageSize + _rowCount;

    final showing = Text(
      context.t.lobby.board.showing(from: from, to: to, total: _total),
      style: AppText.caption,
    );

    final buttons = Row(
      mainAxisSize: .min,
      children: [
        PagerButton(
          label: '‹',
          active: false,
          onTap: _onPrev,
          semanticLabel: context.t.lobby.board.pagePrev,
        ),
        for (final page in _window) ...[
          const SizedBox(width: 6),
          PagerButton(
            label: '${page + 1}',
            active: page == _pageNumber,
            onTap: page == _pageNumber ? null : () => _onGoTo(page),
          ),
        ],
        const SizedBox(width: 6),
        PagerButton(
          label: '›',
          active: false,
          onTap: _onNext,
          semanticLabel: context.t.lobby.board.pageNext,
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      // `.lobby-pager` stacks at ≤460: the count and three-plus page numbers do
      // not fit one line on a small phone, and the numbers are the half you tap.
      // The window, because that is what the media query asks about.
      child: AdaptiveWindow(
        at: Breakpoints.tinyPhone,
        narrow: (_) => Column(
          crossAxisAlignment: .stretch,
          children: [
            showing,
            const SizedBox(height: 12),
            Center(child: buttons),
          ],
        ),
        wide: (_) => Row(
          children: [
            Expanded(child: showing),
            buttons,
          ],
        ),
      ),
    );
  }

  /// The page numbers to draw: a window around the current page, clamped to the
  /// ends, so a lobby with forty pages does not render forty buttons.
  Iterable<int> get _window {
    if (_totalPages <= 0) {
      return const [0];
    }

    final start = (_pageNumber - _pagerWindow ~/ 2).clamp(
      0,
      (_totalPages - _pagerWindow).clamp(0, _totalPages),
    );

    return Iterable<int>.generate(
      _pagerWindow.clamp(0, _totalPages),
      (offset) => start + offset,
    );
  }
}

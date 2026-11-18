import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/network/api/not_found.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/skeleton_rows.dart';
import 'package:playchess2earn/src/features/puzzles/integration/widgets.dart';
import 'package:playchess2earn/src/features/responsible/integration/refusal_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/sponsor/integration/blocks.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/arena_faq_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/arena_progress_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/boards_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/featured_board_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/following_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/invite_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/my_position_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/next_event_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/organizer_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/pairing_banner_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/prize_race_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/sponsor_reach_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/sponsor_slot_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/standings_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_chat_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_hero_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_sponsor_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_join_dialog.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/eligibility_nav_pill.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/eligibility_panel.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/section_nav.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_cta.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_rail_layout.dart';

/// One tournament: what it is, who is in it, and how you get in.
class TournamentPage extends HookConsumerWidget {
  const TournamentPage({super.key, required this.tournamentId, this.invite});

  final String tournamentId;

  /// Invite token carried by a `/t/{slug}` link, needed to enter a private
  /// tournament and otherwise absent.
  final String? invite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments;
    final detail = ref.watch(tournamentProvider(tournamentId));
    final viewer = ref.watch(currentUserProvider).value;
    final isBusy = useState(false);

    Future<void> run(Future<void> Function() action, String failure) async {
      if (isBusy.value) return;

      isBusy.value = true;

      try {
        await action();

        ref.invalidate(tournamentProvider(tournamentId));
        ref.invalidate(tournamentEligibilityProvider(tournamentId));
        ref.invalidate(tournamentStandingsProvider(tournamentId, 0));
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(responsibleRefusalText(context, error) ?? failure),
            ),
          );
        }
      } finally {
        isBusy.value = false;
      }
    }

    final width = MediaQuery.sizeOf(context).width;
    final isPhone = width <= Breakpoints.phone;

    // The nav lives outside the scroll view and drives it, so both have to be
    // held here rather than inside the frame.
    final scroll = useScrollController();
    final anchors = useMemoized(
      () => (
        standings: GlobalKey(debugLabel: 'standings'),
        boards: GlobalKey(debugLabel: 'boards'),
      ),
    );

    // One closure for both entry surfaces — the header's call to action and the
    // pill in the section nav. Two copies would be two chances to forget the
    // fee dialog.
    void join(Tournament tournament) => run(() async {
      // The fee is confirmed before it is escrowed; a free tournament skips
      // the dialog rather than asking nothing.
      final isConfirmed = await showTournamentJoinDialog(
        context,
        tournament: tournament,
      );

      if (!isConfirmed) return;

      await ref
          .read(joinTournamentUseCaseProvider)
          .call(tournamentId: tournamentId, inviteToken: invite);
    }, t.errors.join);

    return ColoredBox(
      color: Palette.navy1,
      child: _PageFrame(
        width: width,
        tournamentId: tournamentId,
        isPhone: isPhone,
        scroll: scroll,
        nav: detail.value == null
            ? null
            : _SectionNav(
                tournament: detail.value!,
                scroll: scroll,
                anchors: anchors,
                isPhone: isPhone,
                isBusy: isBusy.value,
                onJoin: () => join(detail.value!),
              ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isPhone ? AppLayout.sidePaddingFor(width) : 0,
            24,
            isPhone ? AppLayout.sidePaddingFor(width) : 0,
            AppLayout.contentBottomPadding,
          ),
          child: detail.when(
            loading: () => const _PageLoading(),
            // A tournament id that does not exist is not a broken page — it
            // is the same "this square is off the board" every other dead link
            // gets. Only a genuine failure keeps the retry-shaped message.
            error: (error, _) => isNotFoundError(error)
                ? const NotFoundPage()
                : _PageError(
                    message: t.errors.loadTournament,
                    onRetry: () =>
                        ref.invalidate(tournamentProvider(tournamentId)),
                  ),
            data: (tournament) => _Body(
              tournament: tournament,
              anchors: anchors,
              scroll: scroll,
              viewerId: viewer?.id,
              viewerNickname: viewer?.nickname,
              isPhone: isPhone,
              isBusy: isBusy.value,
              onJoin: () => join(tournament),
              onLeave: () => run(
                () =>
                    ref.read(leaveTournamentUseCaseProvider).call(tournamentId),
                t.errors.leave,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The sections the nav can reach. A record rather than three parameters —
/// they always travel together.
/// The sections the nav can jump to.
///
/// Entry conditions are deliberately not among them: the item was emitted for
/// every viewer while its anchor only existed for a signed-in one, so a guest
/// got a tab that silently did nothing when tapped. The pill in the nav's own
/// trailing slot answers that question now, without a jump.
typedef _Anchors = ({GlobalKey standings, GlobalKey boards});

/// The page's own section strip: what is on it, and how big each part is.
class _SectionNav extends ConsumerWidget {
  const _SectionNav({
    required this.tournament,
    required this.scroll,
    required this.anchors,
    required this.isPhone,
    required this.isBusy,
    required this.onJoin,
  });

  final Tournament tournament;
  final ScrollController scroll;
  final _Anchors anchors;
  final bool isPhone;
  final bool isBusy;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments;
    final isLive = tournament.status.isLive;
    final boards = isLive
        ? ref.watch(tournamentBoardsProvider(tournament.id)).value?.length
        : null;

    // Watched here rather than threaded down: the same autoDispose family
    // instance the body reads, so this costs no second request.
    final eligibility = ref
        .watch(tournamentEligibilityProvider(tournament.id))
        .value;

    return SectionNav(
      controller: scroll,
      // On a phone the strip is already a horizontal scroller inside a 360px
      // screen, and a 320px dropdown pinned to its right edge is unusable — so
      // there the card in the column stays the entry surface instead.
      trailing: isPhone || eligibility == null || tournament.status.isTerminal
          ? null
          : EligibilityNavPill(
              eligibility: eligibility,
              recordingMode: tournament.recordingMode,
              isBusy: isBusy,
              onJoin: onJoin,
            ),
      items: [
        SectionNavItem(
          label: tournament.status == .scheduled
              ? t.standings.playersTitle
              : t.standings.standingsTitle,
          anchor: anchors.standings,
          count: tournament.playerCount,
        ),
        if (isLive)
          SectionNavItem(
            label: t.boards.title,
            anchor: anchors.boards,
            count: boards,
          ),
      ],
    );
  }
}

/// Places the arena chat relative to the page.
///
/// Three tiers, matching `GamePage`'s vocabulary rather than inventing a
/// second one. The two wide tiers put the chat in a rail **outside** the scroll
/// view — that is the whole point of the design's persistent rail, and wrapping
/// the pair in one scroll view would let it slide away with the standings. The
/// phone tier gets its own scroll and a pinned tab bar, because a rail and a
/// tournament table cannot share 500 logical pixels.
class _PageFrame extends HookWidget {
  const _PageFrame({
    required this.width,
    required this.tournamentId,
    required this.isPhone,
    required this.scroll,
    required this.nav,
    required this.child,
  });

  static const double _railWidth = 392;
  static const double _narrowRailWidth = 320;

  final double width;
  final String tournamentId;
  final bool isPhone;

  /// Shared with the section nav, which sits outside the scroll view and moves
  /// it — the whole point of a strip that stays put.
  final ScrollController scroll;
  final Widget? nav;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tab = useState(_TournamentTab.arena);

    if (isPhone) {
      return Column(
        children: [
          Expanded(
            child: tab.value == .arena
                ? Column(
                    children: [
                      ?nav,
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scroll,
                          child: child,
                        ),
                      ),
                    ],
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    child: _Rail(tournamentId: tournamentId),
                  ),
          ),
          _MobileTabBar(
            selected: tab.value,
            onSelect: (value) => tab.value = value,
          ),
        ],
      );
    }

    // Between the phone and the tablet rung the mockup drops to one column and
    // un-sticks the chat rather than keeping a 320px rail. An iPad at 834 was
    // landing in the wide branch and reading the arena through a third of the
    // window.
    if (width <= Breakpoints.tablet) {
      return Column(
        children: [
          if (nav != null) PageContent(top: 0, bottom: 0, child: nav!),
          Expanded(
            child: SingleChildScrollView(
              controller: scroll,
              child: PageContent(
                top: 0,
                bottom: 0,
                child: Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    child,
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 420,
                      child: _Rail(tournamentId: tournamentId),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    final isWide = width > Breakpoints.desktop;

    return Row(
      crossAxisAlignment: .start,
      children: [
        Expanded(
          child: Column(
            children: [
              if (nav != null) PageContent(top: 0, bottom: 0, child: nav!),
              Expanded(
                child: SingleChildScrollView(
                  controller: scroll,
                  child: PageContent(top: 0, bottom: 0, child: child),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 24, 16, 24),
          child: SizedBox(
            width: isWide ? _railWidth : _narrowRailWidth,
            child: _Rail(tournamentId: tournamentId),
          ),
        ),
      ],
    );
  }
}

/// The rail needs the tournament itself — its phase decides whether board
/// channels mean anything, and its brand decides whether the sponsor card
/// belongs — and reads it itself so the frame stays layout-only.
class _Rail extends ConsumerWidget {
  const _Rail({required this.tournamentId});

  final String tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tournament = ref.watch(tournamentProvider(tournamentId)).value;
    final isLive = tournament?.status.isLive ?? false;

    final chat = TournamentChatBlock(
      tournamentId: tournamentId,
      isLive: isLive,
    );

    if (tournament == null || tournament.sponsorName == null) return chat;

    // Above the chat, not below it: both are placements the brand paid for, and
    // a chat that fills the rail would push them off the bottom. The missions
    // card goes on top of the sponsor card because it is the one with something
    // to collect — and it draws nothing at all when the viewer has no missions
    // here, so an unsponsored rail is unchanged.
    return TournamentRailLayout(
      cards: [
        MissionCardBlock(tournamentId: tournamentId),
        TournamentSponsorBlock(tournament: tournament),
        // The winner's question comes after the brand's own card and draws
        // nothing for anybody it is not asked of.
        MediaConsentCard(tournamentId: tournamentId),
      ],
      chat: chat,
    );
  }
}

enum _TournamentTab { arena, chat }

class _MobileTabBar extends StatelessWidget {
  const _MobileTabBar({required this.selected, required this.onSelect});

  final _TournamentTab selected;
  final ValueChanged<_TournamentTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.tournaments.chat;

    return Container(
      decoration: const BoxDecoration(
        color: Palette.navy2,
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _MobileTabButton(
              label: l10n.arenaTab,
              isSelected: selected == .arena,
              onTap: () => onSelect(.arena),
            ),
            _MobileTabButton(
              label: l10n.tab,
              isSelected: selected == .chat,
              onTap: () => onSelect(.chat),
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileTabButton extends StatelessWidget {
  const _MobileTabButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: .opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                width: 2,
                color: isSelected ? Palette.yellow : Colors.transparent,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: .center,
            style: isSelected
                ? AppText.captionStrong.copyWith(color: Palette.yellow)
                : AppText.caption,
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.tournament,
    required this.anchors,
    required this.scroll,
    required this.viewerId,
    required this.viewerNickname,
    required this.isPhone,
    required this.isBusy,
    required this.onJoin,
    required this.onLeave,
  });

  final Tournament tournament;
  final _Anchors anchors;
  final ScrollController scroll;
  final int? viewerId;
  final String? viewerNickname;
  final bool isPhone;
  final bool isBusy;
  final VoidCallback onJoin;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSignedIn = viewerNickname != null;
    final isOrganizer = viewerNickname == tournament.organizer.nickname;

    // The verdict is only meaningful for a signed-in viewer; a guest is asked
    // to sign in long before eligibility is the question.
    final eligibility = isSignedIn
        ? ref.watch(tournamentEligibilityProvider(tournament.id)).value
        : null;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _Breadcrumb(name: tournament.name),
        const SizedBox(height: 14),
        TournamentHeroBlock(
          tournament: tournament,
          // Read only while the arena runs: before and after it there are no
          // boards to be watching.
          viewersNow: tournament.status.isLive
              ? ref
                    .watch(tournamentReachProvider(tournament.id))
                    .value
                    ?.viewersNow
              : null,
          cta: TournamentCta(
            tournament: tournament,
            eligibility: eligibility,
            isSignedIn: isSignedIn,
            isBusy: isBusy,
            onJoin: onJoin,
            onLeave: onLeave,
            onSignIn: () => const SignInRoute().go(context),
            // The final table is on this page; the button's job is to take
            // you to it, not to a route that does not exist.
            onResults: () =>
                SectionNav.scrollToAnchor(scroll, anchors.standings),
          ),
        ),
        if (tournament.status.isLive) ...[
          const SizedBox(height: 18),
          PrizeRaceBlock(tournament: tournament),
          const SizedBox(height: 18),
          FeaturedBoardBlock(tournament: tournament),
        ],
        // The timeline stands in every phase, as the mockup draws it: what is
        // ahead before the start, how far along during, that it is done after.
        const SizedBox(height: 18),
        ArenaProgressBlock(tournament: tournament),
        // Over or cancelled: the one thing left to do here is go on to the
        // next event, so that sits directly under the verdict.
        if (tournament.status.isTerminal) ...[
          const SizedBox(height: 18),
          NextEventBlock(tournamentId: tournament.id),
        ],
        // The pairing banner is the one thing a waiting player can act on, so
        // it sits above the field rather than under it.
        if (tournament.status.isLive &&
            tournament.isJoined &&
            viewerId != null) ...[
          const SizedBox(height: 18),
          PairingBannerBlock(tournament: tournament, userId: viewerId!),
          const SizedBox(height: 18),
          MyPositionBlock(tournament: tournament),
        ],
        const SizedBox(height: 18),
        KeyedSubtree(
          key: anchors.standings,
          child: StandingsBlock(tournament: tournament),
        ),
        if (tournament.status.isLive) ...[
          const SizedBox(height: 18),
          KeyedSubtree(
            key: anchors.boards,
            child: BoardsBlock(
              tournamentId: tournament.id,
              status: tournament.status,
            ),
          ),
        ],
        // On a phone only: the nav pill is the entry surface everywhere else,
        // and two checklists on one screen is one too many.
        if (eligibility != null && isPhone) ...[
          const SizedBox(height: 18),
          EligibilityPanel(eligibility: eligibility),
        ],
        // Only for somebody who can have follows at all.
        if (isSignedIn) ...[
          const SizedBox(height: 18),
          FollowingBlock(tournament: tournament),
        ],
        // The mockup puts a puzzle in every phase: before the start you are
        // waiting for it to begin, during it you are waiting to be paired.
        if (!tournament.status.isTerminal) ...[
          const SizedBox(height: 18),
          const PuzzleWarmUp(),
        ],
        // An event nobody is backing yet says the slot is free; one that is
        // backed shows what the placement is reaching instead. The mockup pairs
        // the reach panel with the missions card, and both belong to the brand.
        if (tournament.sponsorName == null &&
            !tournament.status.isTerminal) ...[
          const SizedBox(height: 18),
          const SponsorSlotBlock(),
        ] else if (tournament.sponsorName != null) ...[
          const SizedBox(height: 18),
          SponsorReachBlock(tournamentId: tournament.id),
        ],
        // Anyone who is in a private tournament can bring someone to it: the
        // link is built from the public slug, so holding it back was a product
        // choice rather than a safety one, and the mockup shows it to every
        // entrant.
        if (tournament.visibility.isPrivate &&
            (isOrganizer || tournament.isJoined)) ...[
          const SizedBox(height: 18),
          InviteBlock(slug: tournament.slug),
        ],
        if (isOrganizer) ...[
          const SizedBox(height: 18),
          OrganizerBlock(tournament: tournament),
        ],
        const SizedBox(height: 18),
        ArenaFaqBlock(
          isRated: tournament.isRated,
          isLive: !tournament.status.isTerminal,
        ),
      ],
    );
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => const TournamentsRoute().go(context),
          behavior: .opaque,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Text(
              context.t.tournaments.backToLobby,
              style: AppText.caption,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text('/', style: AppText.captionFaint),
        ),
        Flexible(
          child: Text(name, style: AppText.captionStrong, overflow: .ellipsis),
        ),
      ],
    );
  }
}

/// The page before its tournament arrives, in the page's own shape: the
/// header's block and the standings' rows (EG-733), so what lands lands where
/// the eye already is instead of a centred spinner giving way to a page.
class _PageLoading extends StatelessWidget {
  const _PageLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Container(
          height: 180,
          decoration: BoxDecoration(
            color: Palette.navy3,
            borderRadius: AppRadii.brMd,
          ),
        ),
        const SizedBox(height: 16),
        const SurfaceCard(
          padding: EdgeInsets.all(20),
          child: SkeletonRows(rowCount: 6, rowHeight: 48),
        ),
      ],
    );
  }
}

/// A tournament that failed to load, with the way out — the only one used to
/// be the browser's reload.
class _PageError extends StatelessWidget {
  const _PageError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      title: message,
      icon: Icons.cloud_off_rounded,
      action: GhostButton(
        onPressed: onRetry,
        child: Text(context.t.tournaments.errors.retry),
      ),
      padding: const EdgeInsets.symmetric(vertical: 88),
    );
  }
}

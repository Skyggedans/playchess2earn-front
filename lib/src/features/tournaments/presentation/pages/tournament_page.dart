import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/arena_faq_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/arena_progress_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/boards_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/my_position_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/pairing_banner_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/invite_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/organizer_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/standings_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_hero_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_join_dialog.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/eligibility_panel.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_cta.dart';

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
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(failure)));
        }
      } finally {
        isBusy.value = false;
      }
    }

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.contentSidePadding,
                24,
                AppLayout.contentSidePadding,
                AppLayout.contentBottomPadding,
              ),
              child: detail.when(
                loading: () => const _PageLoading(),
                error: (_, _) => _PageError(message: t.errors.loadTournament),
                data: (tournament) => _Body(
                  tournament: tournament,
                  viewerId: viewer?.id,
                  viewerNickname: viewer?.nickname,
                  isBusy: isBusy.value,
                  onJoin: () => run(() async {
                    // The fee is confirmed before it is escrowed; a free
                    // tournament skips the dialog rather than asking nothing.
                    final isConfirmed = await showTournamentJoinDialog(
                      context,
                      tournament: tournament,
                    );

                    if (!isConfirmed) return;

                    await ref
                        .read(joinTournamentUseCaseProvider)
                        .call(tournamentId: tournamentId, inviteToken: invite);
                  }, t.errors.join),
                  onLeave: () => run(
                    () => ref
                        .read(leaveTournamentUseCaseProvider)
                        .call(tournamentId),
                    t.errors.leave,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.tournament,
    required this.viewerId,
    required this.viewerNickname,
    required this.isBusy,
    required this.onJoin,
    required this.onLeave,
  });

  final Tournament tournament;
  final int? viewerId;
  final String? viewerNickname;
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
          cta: TournamentCta(
            tournament: tournament,
            eligibility: eligibility,
            isSignedIn: isSignedIn,
            isBusy: isBusy,
            onJoin: onJoin,
            onLeave: onLeave,
            onSignIn: () => const SignInRoute().go(context),
            onResults: () {},
          ),
        ),
        if (tournament.status.isLive) ...[
          const SizedBox(height: 18),
          ArenaProgressBlock(tournament: tournament),
        ],
        // The pairing banner is the one thing a waiting player can act on, so
        // it sits above the field rather than under it.
        if (tournament.status.isLive && tournament.isJoined && viewerId != null) ...[
          const SizedBox(height: 18),
          PairingBannerBlock(tournament: tournament, userId: viewerId!),
          const SizedBox(height: 18),
          MyPositionBlock(tournament: tournament),
        ],
        const SizedBox(height: 18),
        StandingsBlock(tournament: tournament),
        if (tournament.status.isLive) ...[
          const SizedBox(height: 18),
          BoardsBlock(tournamentId: tournament.id),
        ],
        if (eligibility != null) ...[
          const SizedBox(height: 18),
          EligibilityPanel(eligibility: eligibility),
        ],
        if (isOrganizer) ...[
          if (tournament.visibility.isPrivate) ...[
            const SizedBox(height: 18),
            InviteBlock(slug: tournament.slug),
          ],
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

class _PageLoading extends StatelessWidget {
  const _PageLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 96),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _PageError extends StatelessWidget {
  const _PageError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 88),
      child: Center(child: Text(message, style: AppText.bodyDim)),
    );
  }
}

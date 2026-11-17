import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/core/widgets/ring.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/lobby/integration/challenges.dart';
import 'package:playchess2earn/src/features/recording/integration/capture_adapter.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/integration/providers.dart';
import 'package:playchess2earn/src/features/sponsor/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_activity_provider.dart';
import 'package:playchess2earn/src/features/user/application/referral_provider.dart';
import 'package:playchess2earn/src/features/user/application/trophies_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_activity.dart';
import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_sponsor.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/game_mode.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/identity_links.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_view_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/referral_format.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/trophy_state.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/trophy_cabinet.dart';

/// The "About me" rail card: real name, member metadata, bio and identity
/// links. Name/bio/links come from the real [aboutUser]; the country/member
/// meta line reuses the already-formatted values on [user]. Empty fields hide
/// their own row.
class AboutCard extends StatelessWidget {
  const AboutCard({
    super.key,
    required this.user,
    required this.aboutUser,
    required this.isOwn,
  });

  final ProfileUser user;
  final User? aboutUser;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    final realName = [aboutUser?.firstName, aboutUser?.lastName]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');

    final bio = aboutUser?.bio?.trim() ?? '';

    final links = aboutUser == null
        ? const <IdentityLink>[]
        : identityLinksOf(aboutUser!);

    return PfCard(
      title: context.t.user.profile.overview.aboutMe,
      // There is no /profile/edit route and there need not be: the editor is
      // the Profile section of Settings, and a bare /settings resolves to it
      // (`SettingsSection.fromSlug`). The header's own button goes the same way.
      action: isOwn
          ? PfCardLink(
              label: context.t.user.profile.actions.edit,
              onTap: () => context.go('/settings'),
            )
          : null,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          if (realName.isNotEmpty) ...[
            Text(realName, style: AppText.actionStrong),
            const SizedBox(height: 3),
          ],
          Text(
            context.t.user.profile.overview.aboutMeta(
              country: user.country,
              member: user.member,
            ),
            style: AppText.caption,
          ),
          if (bio.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              bio,
              style: AppText.body.copyWith(height: 1.55, color: Palette.inkDim),
            ),
          ],
          if (links.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...links.expand(
              (link) => [_IdentityRow(link: link), const SizedBox(height: 7)],
            ),
          ],
        ],
      ),
    );
  }
}

class _IdentityRow extends StatelessWidget {
  const _IdentityRow({required this.link});

  final IdentityLink link;

  @override
  Widget build(BuildContext context) {
    final label = link.kind.label;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        children: [
          Icon(link.kind.icon, size: 15, color: Palette.yellow),
          const SizedBox(width: 10),
          if (label.isNotEmpty) ...[
            Text(
              label,
              style: AppText.captionMedium.copyWith(color: Palette.inkDim),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              link.value,
              overflow: .ellipsis,
              style: AppText.captionMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// The "Friends" rail preview: a 4-column grid of presence-tagged avatars,
/// loaded from the real friends list.
class FriendsPreviewCard extends ConsumerWidget {
  const FriendsPreviewCard({
    super.key,
    required this.userId,
    required this.isOwn,
    required this.onSeeAll,
  });

  final int? userId;
  final bool isOwn;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = userId;

    final friends = id == null
        ? const <Friend>[]
        : (ref.watch(friendsProvider(id)).value ?? const <Friend>[]);

    final preview = friends.take(8).toList();

    return PfCard(
      title: context.t.user.profile.overview.friends,
      action: PfCardLink(
        label: isOwn
            ? context.t.user.profile.actions.manage
            : context.t.user.profile.actions.seeAll,
        onTap: onSeeAll,
      ),
      child: preview.isEmpty
          ? EmptyState.line(context.t.user.profile.overview.noFriends)
          : GridView.count(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.82,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: preview
                  .map((friend) => _FriendTile(friend: friend))
                  .toList(),
            ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  const _FriendTile({required this.friend});

  final Friend friend;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openUserProfile(context, friend.nickname),
      behavior: .opaque,
      child: Column(
        mainAxisSize: .min,
        children: [
          Stack(
            clipBehavior: .none,
            children: [
              TileAvatar(
                name: friend.nickname,
                imageUrl: friend.avatarUrl,
                size: 46,
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: _statusColor(friend.presence),
                    shape: .circle,
                    border: Border.all(color: Palette.navy2, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            friend.nickname,
            maxLines: 1,
            overflow: .ellipsis,
            style: AppText.captionMedium.copyWith(fontSize: 11.5),
          ),
        ],
      ),
    );
  }

  Color _statusColor(FriendPresence presence) => switch (presence) {
    .online => Palette.green,
    .playing => Palette.yellow,
    .offline => Palette.inkFaint,
  };
}

/// The "Latest activity" rail card: a dated list of what this player has been
/// doing, composed server-side from the ledger, reputation events and a day's
/// play.
///
/// A visitor and the owner get different rows from the same endpoint — money
/// arrives absent, not zeroed, for anyone who may not see it — so this widget
/// renders whatever it is handed and never decides who may see what.
class ActivityCard extends ConsumerWidget {
  const ActivityCard({super.key, required this.userId});

  final int? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.overview;
    final id = userId;

    if (id == null) {
      return PfCard(
        isPadded: false,
        title: t.latestActivity,
        child: _ActivityNote(text: t.activityEmpty),
      );
    }

    return PfCard(
      isPadded: false,
      title: t.latestActivity,
      child: ref
          .watch(profileActivityProvider(id))
          .when(
            data: (activity) => activity.isEmpty
                ? _ActivityNote(text: t.activityEmpty)
                : Column(
                    children: activity.indexed
                        .map(
                          (entry) => _ActivityRow(
                            activity: entry.$2,
                            hasDivider: entry.$1 < activity.length - 1,
                          ),
                        )
                        .toList(),
                  ),
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            error: (_, _) => _ActivityNote(text: t.activityCantLoad),
          ),
    );
  }
}

class _ActivityNote extends StatelessWidget {
  const _ActivityNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return EmptyState.line(
      text,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.activity, required this.hasDivider});

  final ProfileActivity activity;
  final bool hasDivider;

  @override
  Widget build(BuildContext context) {
    final delta = _delta(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: hasDivider ? Palette.line : Colors.transparent,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          SizedBox(
            width: 44,
            child: Text(
              DateFormat.MMMd(appDateLocale).format(activity.at),
              style: AppText.captionMedium.copyWith(fontSize: 12),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              _sentence(context),
              style: AppText.body.copyWith(fontSize: 13.5, height: 1.45),
            ),
          ),
          if (delta != null) ...[
            const SizedBox(width: 10),
            Text(
              delta.$1,
              style: AppText.bodyStrong.copyWith(
                fontSize: 13.5,
                color: delta.$2,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// The sentence is the client's, keyed off the kind — the server sends the
  /// parts (a name, a count, a delta) and never prose, so translations do not
  /// need a server-side i18n stack.
  String _sentence(BuildContext context) {
    final t = context.t.user.profile.overview;
    final counts = activity.counts;

    return switch (activity.kind) {
      // Two keys rather than an ICU plural: slang cannot use one placeholder
      // both as a value and as the plural selector, and "1 Bullet games" is
      // the kind of thing a reader notices. The record itself is W/D/L rather
      // than words, which sidesteps three more plural forms in one line.
      .gamesPlayed when counts != null =>
        counts.games == 1
            ? t.actGamesPlayedOne(
                speed: speedModeKey(counts.speed),
                record: t.actGamesRecord(
                  wins: counts.wins,
                  draws: counts.draws,
                  losses: counts.losses,
                ),
              )
            : t.actGamesPlayed(
                games: counts.games,
                speed: speedModeKey(counts.speed),
                record: t.actGamesRecord(
                  wins: counts.wins,
                  draws: counts.draws,
                  losses: counts.losses,
                ),
              ),
      .gamesPlayed => t.activityEmpty,
      .tournamentPrize =>
        activity.subjectName == null
            ? t.actTournamentPrizeUnnamed
            : t.actTournamentPrize(name: activity.subjectName!),
      .referralBonus => t.actReferralBonus,
      .missionReward => t.actMissionReward,
      .fairPlayRefund => t.actFairPlayRefund,
      .deposit => t.actDeposit,
      .reputation => t.actReputation,
      // Filtered out at the data boundary; a row that reached here anyway
      // should say nothing rather than render a blank.
      .unknown => '',
    };
  }

  /// The figure on the right, and its colour.
  ///
  /// Money first when there is any, then rating, then reputation — one row
  /// carries at most one number, and money is the one a reader scans for.
  /// Absent money (a visitor's view) simply drops the column.
  (String, Color)? _delta(BuildContext context) {
    final amount = activity.amountUsd;
    final rating = activity.ratingDelta;
    final reputation = activity.reputationDelta;

    if (amount != null && amount != 0) {
      final sign = amount > 0 ? '+' : '-';

      return (
        '$sign\$${amount.abs().toStringAsFixed(2)}',
        amount > 0 ? Palette.green : Palette.red,
      );
    }

    if (rating != null && rating != 0) {
      return (
        rating > 0 ? '+$rating' : '$rating',
        rating > 0 ? Palette.green : Palette.red,
      );
    }

    if (reputation != null && reputation != 0) {
      return (
        reputation > 0 ? '+$reputation rep' : '$reputation rep',
        reputation > 0 ? Palette.green : Palette.red,
      );
    }

    return null;
  }
}

/// The own-profile "Upcoming challenges" gold card: the signed-in user's
/// pending incoming challenges with a count header, a collapse/expand control
/// and accept/decline rows. Hidden while the list is empty. Kept live by the
/// notifications feature, which refreshes the list when challenge
/// notifications arrive over STOMP or a challenge is resolved from the bell.
class ChallengesCard extends HookConsumerWidget {
  const ChallengesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items =
        ref.watch(incomingChallengesControllerProvider).value ?? const <Game>[];

    final isExpanded = useState(false);

    if (items.isEmpty) return const SizedBox.shrink();

    final visible = isExpanded.value ? items : items.take(1).toList();

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: const BoxDecoration(
        gradient: primaryGradient,
        borderRadius: AppRadii.brLg,
        boxShadow: primaryShadow,
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Text(
                context.t.user.profile.overview.upcomingChallenges,
                style: AppText.bodyStrong.copyWith(
                  fontSize: 16.5,
                  color: Palette.onPrimary,
                ),
              ),
              const SizedBox(width: 9),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: const BoxDecoration(
                  color: Palette.navy1,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                child: Text(
                  '${items.length}',
                  style: AppText.bodyStrong.copyWith(
                    fontSize: 11.5,
                    color: Palette.yellowSoft,
                  ),
                ),
              ),
              const Spacer(),
              if (items.length > 1)
                GestureDetector(
                  onTap: () => isExpanded.value = !isExpanded.value,
                  child: Text(
                    isExpanded.value
                        ? context.t.user.profile.overview.collapse
                        : context.t.user.profile.overview.showAll,
                    style: AppText.bodyStrong.copyWith(
                      fontSize: 12.5,
                      color: Palette.onPrimary,
                      decoration: .underline,
                    ),
                  ),
                ),
            ],
          ),
          ...visible.indexed.map(
            // Keyed by the challenge, so an Accept still busy stays with its
            // own challenge when the list changes around it.
            (entry) => _ChallengeItem(
              key: ValueKey(entry.$2.id),
              challenge: entry.$2,
              hasDivider: entry.$1 > 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeItem extends HookConsumerWidget {
  const _ChallengeItem({
    super.key,
    required this.challenge,
    required this.hasDivider,
  });

  final Game challenge;
  final bool hasDivider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenger = challenge.creator;

    // Accept's busy flag. A recorded challenge asks for its capture in the
    // press, and the browser's picker stays open for as long as the player
    // takes.
    final isAccepting = useRef(false);

    void say(String message) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }

    void showUnavailable() =>
        say(context.t.user.profile.overview.challengeUnavailable);

    /// Accepts the challenge. A recorded one asks for the screen, the camera
    /// and the microphone in the press itself, before the accept — the screen
    /// picker needs the click's user activation — and declares what the
    /// browser can share. A source the browser refused accepts nothing and
    /// leaves the challenge on the card.
    Future<void> accept() async {
      if (isAccepting.value) return;

      // Busy from the press, before the grant is asked for: a second press
      // while the picker is open must neither ask again nor be refused as a
      // second table.
      isAccepting.value = true;

      try {
        // Nothing is awaited before this: the screen is asked for first, in
        // the click's user activation.
        final seating = await ref
            .read(captureGrantProvider.notifier)
            .seat(
              isRecordable: challenge.recordable,
              // Read inside the call, once the grant is in: the browser's
              // prompts can outlast this card and its controller.
              call: (screenCapable) => ref
                  .read(incomingChallengesControllerProvider.notifier)
                  .accept(challenge, screenCapable: screenCapable),
              seatOf: (game) => .seated(game.id),
            );

        if (!context.mounted) return;

        switch (seating) {
          case CaptureSeatRefused(:final refusal):
            say(captureRefusalText(context, refusal));
          case CaptureSeated(result: final game):
            context.go('/${game.id}');
        }
      } catch (error) {
        if (context.mounted) {
          say(
            fullTableHeldText(context, error) ??
                context.t.user.profile.overview.challengeUnavailable,
          );
        }
      } finally {
        if (context.mounted) isAccepting.value = false;
      }
    }

    Future<void> decline() async {
      try {
        await ref
            .read(incomingChallengesControllerProvider.notifier)
            .decline(challenge);
      } catch (_) {
        if (context.mounted) showUnavailable();
      }
    }

    return Container(
      margin: EdgeInsets.only(top: hasDivider ? 13 : 12),
      padding: EdgeInsets.only(top: hasDivider ? 13 : 0),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: hasDivider ? const Color(0x2E2A1D0C) : Colors.transparent,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            context.t.user.profile.overview.joinChallenge(
              opponent: challenger?.nickname ?? challenge.creatorNickname ?? '',
              rating: challenger?.rating ?? 1500,
            ),
            style: AppText.body.copyWith(
              fontSize: 13.5,
              color: Palette.onPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _ChallengeMode(challenge: challenge)),
              CoinAmount(
                amount: formatMoneyNoTrailingZeroes(challenge.bet),
                size: 13,
                color: Palette.onPrimary,
                style: AppText.bodyStrong.copyWith(
                  fontSize: 14.5,
                  color: Palette.onPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: _ChallengeButton(
                  label: context.t.user.profile.actions.accept,
                  color: Palette.green,
                  onTap: accept,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ChallengeButton(
                  label: context.t.user.profile.actions.decline,
                  color: Palette.red,
                  onTap: decline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The mode line of a challenge row: the variant's icon and label — or, for
/// classic chess, the speed bucket's — followed by the time control,
/// dark-on-gold per the mockup.
class _ChallengeMode extends StatelessWidget {
  const _ChallengeMode({required this.challenge});

  final Game challenge;

  @override
  Widget build(BuildContext context) {
    final speedClass = GameSpeedClass.fromTimeControl(
      challenge.time.inMinutes,
      challenge.timeIncrement.inSeconds,
    );

    final isClassic = challenge.variant == .classic;
    final label = isClassic
        ? speedClass.label(context)
        : challenge.variant.label(context);

    // Classic chess reads as its speed bucket ("Blitz 3+2"); the classical
    // bucket has no speed icon, so it keeps the variant glyph.
    final Widget icon = switch ((challenge.variant, speedClass)) {
      (.classic, .bullet) => const GameSpeedIcon(
        speed: .bullet,
        size: 17,
        color: Palette.onPrimary,
      ),
      (.classic, .blitz) => const GameSpeedIcon(
        speed: .blitz,
        size: 17,
        color: Palette.onPrimary,
      ),
      (.classic, .rapid) => const GameSpeedIcon(
        speed: .rapid,
        size: 17,
        color: Palette.onPrimary,
      ),
      _ => GameVariantIcon(
        variant: challenge.variant,
        size: 17,
        color: Palette.onPrimary,
      ),
    };

    return Row(
      spacing: 7,
      children: [
        icon,
        Flexible(
          child: Text(
            label,
            overflow: .ellipsis,
            style: AppText.bodyStrong.copyWith(
              fontSize: 14.5,
              color: Palette.onPrimary,
            ),
          ),
        ),
        Text(
          '${challenge.time.inMinutes}+${challenge.timeIncrement.inSeconds}',
          style: AppText.body.copyWith(
            fontSize: 14.5,
            color: Palette.onPrimary,
          ),
        ),
      ],
    );
  }
}

class _ChallengeButton extends StatelessWidget {
  const _ChallengeButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: .center,
        decoration: BoxDecoration(
          color: Palette.navy1,
          borderRadius: const BorderRadius.all(Radius.circular(10)),
        ),
        child: Text(
          label,
          style: AppText.bodyStrong.copyWith(fontSize: 13, color: color),
        ),
      ),
    );
  }
}

/// The own-profile "Referrals" rail card: invite/active/earned stats and a CTA.
/// Both routes lead to the Referrals tab, which is where the link actually
/// lives — this card is a summary, not a second place to copy it from.
class ReferralCard extends ConsumerWidget {
  const ReferralCard({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = context.t.user.profile.overview;
    final summary = ref.watch(referralSummaryProvider).value;

    return PfCard(
      isPadded: false,
      title: overview.referrals,
      action: PfCardLink(
        label: context.t.user.profile.actions.open,
        onTap: onOpen,
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Palette.line)),
            ),
            child: Row(
              children: [
                // Dashes until the summary lands — a placeholder number here
                // would read as a real one.
                _RefStat(
                  value: summary?.invitedCount.toString() ?? '—',
                  label: overview.refInvited,
                  color: Palette.ink,
                ),
                const _Divider(),
                _RefStat(
                  value: summary?.activeCount.toString() ?? '—',
                  label: overview.refActive,
                  color: Palette.green,
                ),
                const _Divider(),
                _RefStat(
                  value: summary == null
                      ? '—'
                      : '\$${formatReferralMoney(summary.earnedTotal)}',
                  label: overview.refEarned,
                  color: Palette.yellow,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                Text(
                  overview.refBlurb,
                  style: AppText.bodyDim.copyWith(fontSize: 13.5),
                ),
                const SizedBox(height: 12),
                GoldButton(
                  onPressed: onOpen,
                  expand: true,
                  child: Text(context.t.user.profile.actions.inviteAFriend),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 1,
      height: 56,
      child: ColoredBox(color: Palette.line),
    );
  }
}

class _RefStat extends StatelessWidget {
  const _RefStat({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        color: Palette.navy2,
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Column(
          mainAxisSize: .min,
          children: [
            Text(
              value,
              style: AppText.display.copyWith(fontSize: 20, color: color),
            ),
            const SizedBox(height: 4),
            Text(
              label.toUpperCase(),
              style: AppText.label.copyWith(fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Overview rail's trophy showcase: the level ring and the four best
/// medals, with a link into the Trophies tab.
///
/// The cabinet itself is [TrophyCabinet], the same widget the Trophies tab's
/// hero draws — the mockup wants it in two places, not two versions of it.
/// The total-XP figure the mockup prints beside the ring is deliberately left
/// on the tab: it needs a grouped number, and every grouped number in the app
/// is still formatted without a locale (EG-644). One ticket fixes those; this
/// card does not add another.
class TrophiesShowcaseCard extends ConsumerWidget {
  const TrophiesShowcaseCard({
    super.key,
    required this.userId,
    required this.onSeeAll,
  });

  final int userId;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile;
    final async = ref.watch(trophiesProvider(userId));

    return PfCard(
      title: t.tabs.trophies,
      action: PfCardLink(label: t.actions.seeAll, onTap: onSeeAll),
      child: async.when(
        // Blank rather than the cabinet's empty line: "earn a trophy to fill
        // your cabinet" is a claim, and while the read is in flight nobody
        // knows whether it is true.
        loading: () => const SizedBox(height: 86),
        error: (_, _) =>
            EmptyState.line(t.trophies.cantLoad, padding: EdgeInsets.zero),
        data: (trophies) => _Showcase(trophies: trophies),
      ),
    );
  }
}

class _Showcase extends StatelessWidget {
  const _Showcase({required this.trophies});

  final List<Trophy> trophies;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;
    final level = playerLevel(totalEarnedXp(trophies));

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          children: [
            Ring(
              pct: level.progress,
              size: 46,
              stroke: 6,
              color: Palette.yellow,
              label: t.levelLabel(level: level.level),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                t.levels[level.nameKey]!,
                style: AppText.actionStrong,
                maxLines: 1,
                overflow: .ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TrophyCabinet(trophies: trophies, medalSize: 40, slotWidth: 66),
      ],
    );
  }
}

/// The Overview rail's sponsor card: the brand this player acts for, or, on
/// one's own profile, an invitation to start funding prize pools.
///
/// One's own card reads one's own brands, drafts and brands under review
/// included. A visitor's reads [sponsor], the brand the profile's payload names
/// (EG-756) — only ever one whose page is public — and the mockup draws no
/// card at all for a profile with no active sponsorship, so a null [sponsor]
/// (an unsponsored player, or a server from before the field) is nothing. The
/// brand's figures and its event list are on the brand's own page, which the
/// "Page →" link reaches; re-aggregating them here would cost a second request
/// on every profile view for numbers that page already presents.
class SponsorCard extends ConsumerWidget {
  const SponsorCard({super.key, required this.isOwn, this.sponsor});

  final bool isOwn;

  /// The brand the viewed profile's player acts for, off their profile.
  final UserSponsor? sponsor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isOwn) {
      final sponsor = this.sponsor;

      if (sponsor == null) return const SizedBox.shrink();

      return _BrandRow(
        slug: sponsor.slug,
        name: sponsor.name,
        logoUrl: sponsor.logoUrl,
        accent: sponsor.accent,
        isVerified: sponsor.isVerified,
      );
    }

    final async = ref.watch(myBrandsProvider);

    // Nothing while the read is in flight or has failed — unlike a brand's own
    // launch page (EG-600), this card is not about brands until it knows there
    // is one, and "become a sponsor" over a failed read would assert that the
    // player has none.
    final brands = async.value;

    if (brands == null) return const SizedBox.shrink();

    final mine = brands
        .where((brand) => brand.status != SponsorStatus.closed)
        .toList();

    if (mine.isEmpty) return const _BecomeSponsor();

    final brand = mine.first;

    return _BrandRow(
      slug: brand.slug,
      name: brand.name,
      logoUrl: brand.logoUrl,
      accent: brand.accent,
      isVerified: brand.status == .verified,
    );
  }
}

class _BecomeSponsor extends StatelessWidget {
  const _BecomeSponsor();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.overview;

    return PfCard(
      title: t.becomeSponsorTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(
            t.becomeSponsorBlurb,
            style: AppText.caption.copyWith(height: 1.5),
          ),
          const SizedBox(height: 12),
          GoldButton(
            onPressed: () => context.go('/sponsors'),
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Text(
              t.becomeSponsorCta,
              style: AppText.captionStrong.copyWith(color: Palette.onPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

/// One brand on the card, from either source: one's own brand summary or the
/// sponsor a visited profile names.
class _BrandRow extends StatelessWidget {
  const _BrandRow({
    required this.slug,
    required this.name,
    required this.logoUrl,
    required this.accent,
    required this.isVerified,
  });

  final String slug;
  final String name;
  final String? logoUrl;
  final String? accent;
  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.overview;

    return PfCard(
      titleWidget: Row(
        children: [
          Flexible(
            child: Text(
              t.sponsorTitle,
              style: AppText.actionStrong,
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
          if (isVerified) ...[
            const SizedBox(width: 8),
            _VerifiedChip(label: t.sponsorVerified),
          ],
        ],
      ),
      action: PfCardLink(
        label: t.sponsorPage,
        onTap: () => context.go('/sponsor/$slug'),
      ),
      child: Row(
        children: [
          BrandLogo(name: name, logoUrl: logoUrl, accent: accent, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: AppText.bodyStrong,
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedChip extends StatelessWidget {
  const _VerifiedChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: Palette.greenFill16,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.check, size: 10, color: Palette.green),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppText.label.copyWith(fontSize: 10, color: Palette.green),
          ),
        ],
      ),
    );
  }
}

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/messages/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/integration/sponsor_beacon_adapter.dart';
import 'package:playchess2earn/src/features/sponsor/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/integration/dialogs.dart';
import 'package:playchess2earn/src/features/user/application/block_provider.dart';
import 'package:playchess2earn/src/features/user/application/follow_provider.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_winner_badge.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/dialogs/block_player_dialog.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/dialogs/report_player_dialog.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_view_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/reputation_band_ui.dart';

/// The profile header: avatar (with presence dot), identity (name, title badge,
/// reputation chip, sponsors' winner badges, activity line), the own/visitor
/// action row, and the five-cell stats strip.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.user,
    required this.userId,
    required this.isOwn,
    required this.onReputationTap,
    this.avatarUrl,
    this.challengePolicy = ChallengePolicy.everyone,
    this.winnerBadges,
    this.backerBadgeLabel,
    this.backerBadgeIcon,
    this.isBot = false,
  });

  final ProfileUser user;
  final int? userId;
  final bool isOwn;
  final VoidCallback onReputationTap;

  /// The stored picture, straight off the [User] the page holds — not a field
  /// on [ProfileUser], which is the header's own view model and has no business
  /// carrying one.
  final String? avatarUrl;

  /// The visited user's challenge-privacy setting — gates the Challenge button.
  final ChallengePolicy challengePolicy;

  /// The sponsors' winner badges, straight off the [User] like [avatarUrl] —
  /// null or empty draws none (EG-763).
  final List<UserWinnerBadge>? winnerBadges;

  /// The Kickstarter backer badge (EG-877), beside the title.
  final String? backerBadgeLabel;
  final String? backerBadgeIcon;

  /// Whether the profile is the computer's (EG-883): the BOT chip beside the
  /// name, and a line under it that says so in words.
  final bool isBot;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 34, bottom: 24),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final avatar = _Avatar(
                isOnline: user.isOnline,
                name: user.name,
                imageUrl: avatarUrl,
              );

              final identity = _Identity(
                user: user,
                onReputationTap: onReputationTap,
                winnerBadges: winnerBadges ?? const [],
                backerBadgeLabel: backerBadgeLabel,
                backerBadgeIcon: backerBadgeIcon,
                isBot: isBot,
              );

              final Widget actions = isOwn
                  ? const _OwnActions()
                  : _VisitorActions(
                      userId: userId,
                      nickname: user.name,
                      challengePolicy: challengePolicy,
                    );

              // Mockup: `.pf-id { flex: 1 }` + `.pf-actions { margin-left:
              // auto }` — the identity absorbs the free space so the actions
              // sit at the right edge; narrow layouts wrap instead.
              if (!constraints.isNarrowerThan(Breakpoints.tablet)) {
                return Row(
                  crossAxisAlignment: .start,
                  children: [
                    avatar,
                    const SizedBox(width: 24),
                    Expanded(child: identity),
                    const SizedBox(width: 24),
                    actions,
                  ],
                );
              }

              return Wrap(
                spacing: 24,
                runSpacing: 18,
                crossAxisAlignment: WrapCrossAlignment.start,
                children: [
                  avatar,
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 240,
                      maxWidth: 560,
                    ),
                    child: identity,
                  ),
                  actions,
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          _StatsStrip(user: user),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.isOnline, required this.name, this.imageUrl});

  final bool isOnline;
  final String name;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      height: 100,
      child: Stack(
        clipBehavior: .none,
        children: [
          TileAvatar(name: name, imageUrl: imageUrl, size: 96),
          if (isOnline)
            Positioned(
              right: -4,
              bottom: -4,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: Palette.green,
                  shape: .circle,
                  border: Border.all(color: Palette.navy1, width: 3),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({
    required this.user,
    required this.onReputationTap,
    required this.winnerBadges,
    required this.backerBadgeLabel,
    required this.backerBadgeIcon,
    required this.isBot,
  });

  final ProfileUser user;
  final VoidCallback onReputationTap;
  final List<UserWinnerBadge> winnerBadges;
  final String? backerBadgeLabel;
  final String? backerBadgeIcon;
  final bool isBot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              user.name,
              style: AppText.display.copyWith(fontSize: 38, height: 1),
            ),
            if (isBot) const BotBadge(),
            if (user.title.isNotEmpty) TitleBadge(title: user.title),
            if (backerBadgeLabel != null)
              BackerBadge(
                label: backerBadgeLabel!,
                icon: backerBadgeIcon,
                isLabelled: true,
              ),
            // Both, or neither: the chip is a number in a band-coloured pill,
            // and one without the other is half a fact.
            if (user.reputation != null && user.reputationBand != null)
              ReputationChip(
                score: user.reputation!,
                band: user.reputationBand!,
                onTap: onReputationTap,
              ),
          ],
        ),
        if (isBot) ...[
          const SizedBox(height: 8),
          Text(context.t.common.bot.profileNote, style: AppText.bodyDim),
        ],
        // The sponsor mockup's "Winner profile badge" sits right under the
        // nickname (design/sponsor-promo.jsx, `.spm-badge { margin-top: 4px }`).
        if (winnerBadges.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: winnerBadges
                .map((badge) => WinnerBadge(badge: badge, isCounted: true))
                .toList(),
          ),
        ],
        const SizedBox(height: 8),
        _MetaLine(
          segments: [
            user.active,
            user.country,
            if (user.member.isNotEmpty)
              context.t.user.profile.status.memberSince(date: user.member),
          ],
        ),
      ],
    );
  }
}

/// The identity meta line — non-empty [segments] separated by faint dots.
class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.segments});

  final List<String> segments;

  @override
  Widget build(BuildContext context) {
    final shown = segments.where((s) => s.isNotEmpty).toList();

    return DefaultTextStyle.merge(
      style: AppText.body.copyWith(color: Palette.inkDim),
      child: Wrap(
        spacing: 14,
        runSpacing: 4,
        children: shown.indexed
            .expand(
              (entry) => [
                if (entry.$1 > 0)
                  Text(
                    '·',
                    style: AppText.body.copyWith(color: Palette.inkFaint),
                  ),
                Text(entry.$2),
              ],
            )
            .toList(),
      ),
    );
  }
}

/// The small gold "CM / GM" title pill (`.title-badge`).
class TitleBadge extends StatelessWidget {
  const TitleBadge({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: const BoxDecoration(
        color: Palette.yellow,
        borderRadius: BorderRadius.all(Radius.circular(5)),
      ),
      child: Text(title, style: AppText.label.copyWith(color: Palette.navy1)),
    );
  }
}

/// A sponsor's winner badge (EG-763): the amber pill the sponsor mockup puts
/// under a winner's nickname (`.spm-badge`), "NORDWING Champion '26" behind a
/// trophy — drawn as an icon, since an emoji glyph falls back to a colour font
/// on Chrome and Android. A place below the first names the place. Like every
/// brand placement it links back to the brand's page.
///
/// [isCounted] marks the profile's badges as the brand's winner-badge
/// placement (EG-785); the brand's own preview of one leaves it off.
class WinnerBadge extends StatelessWidget {
  const WinnerBadge({super.key, required this.badge, this.isCounted = false});

  final UserWinnerBadge badge;

  /// Whether drawing and following this badge count for the brand.
  final bool isCounted;

  @override
  Widget build(BuildContext context) {
    final status = context.t.user.profile.status;
    final year = (badge.wonAt.year % 100).toString().padLeft(2, '0');

    final label = badge.place == 1
        ? status.winnerBadgeChampion(brand: badge.sponsorName, year: year)
        : status.winnerBadgePlace(
            brand: badge.sponsorName,
            place: badge.place,
            year: year,
          );

    final pill = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          if (isCounted) {
            reportSponsorClick(context, badge.sponsorSlug, .winnerBadge);
          }

          context.go('/sponsor/${badge.sponsorSlug}');
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: const BoxDecoration(
            gradient: primaryGradient,
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                size: 14,
                color: Palette.onPrimary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  style: AppText.pill.copyWith(
                    color: Palette.onPrimary,
                    fontWeight: .w900,
                  ),
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!isCounted) return pill;

    return SponsorImpression(
      brand: badge.sponsorSlug,
      placement: .winnerBadge,
      child: pill,
    );
  }
}

/// The reputation pill: a band-coloured dot plus `score · band` (`.pf-rep-chip`).
///
/// Takes the band the server derived rather than deriving one. It used to
/// mirror the backend's thresholds locally, on the reasoning that `UserDto` had
/// never carried a band and threading one through meant moving
/// `ReputationBand` into the backend's `user` module — which turned out not to
/// be true: that enum already lives in the backend's `shared`, so the profile
/// payload could say it at no cost to any module boundary.
class ReputationChip extends StatelessWidget {
  const ReputationChip({
    super.key,
    required this.score,
    required this.band,
    required this.onTap,
  });

  final int score;

  /// The server's, never re-derived here. The client used to compute it from
  /// [score] with its own copy of the ladder, while the Reputation tab on the
  /// same page read the server's — two answers to one question, disagreeing the
  /// day a threshold moves.
  final ReputationBand band;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: Palette.navy3,
          borderRadius: const BorderRadius.all(Radius.circular(999)),
          border: Border.all(color: Palette.line),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: band.color, shape: .circle),
            ),
            const SizedBox(width: 7),
            Text(
              context.t.user.profile.status.reputationChip(
                score: score,
                band: band.label(context),
              ),
              style: AppText.captionStrong,
            ),
          ],
        ),
      ),
    );
  }
}

/// What the owner can do from their own header: open the create wizard the
/// lobby offers, and reach their settings.
///
/// Create tournament is the lobby's button in the lobby's shape — the same
/// `showTournamentCreateDialog` behind it, so an organizer who starts from
/// their profile lands in exactly the wizard they would have found under
/// Tournaments. There is no "my tournaments" list to put it next to: nothing on
/// the server answers that query yet, so the action stands alone.
class _OwnActions extends StatelessWidget {
  const _OwnActions();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.actions;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: .center,
      children: [
        GoldButton(
          onPressed: () => showTournamentCreateDialog(context),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Row(
            mainAxisSize: .min,
            children: [
              const Icon(Icons.add_rounded, size: 17),
              const SizedBox(width: 8),
              Text(
                t.createTournament,
                style: AppText.bodyStrong.copyWith(color: Palette.onPrimary),
              ),
            ],
          ),
        ),
        GhostButton(
          onPressed: () => context.go('/settings'),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Row(
            mainAxisSize: .min,
            children: [
              const Icon(Icons.settings_outlined, size: 16),
              const SizedBox(width: 8),
              Text(t.settings, style: AppText.bodyStrong),
            ],
          ),
        ),
      ],
    );
  }
}

class _VisitorActions extends ConsumerWidget {
  const _VisitorActions({
    required this.userId,
    required this.nickname,
    required this.challengePolicy,
  });

  final int? userId;

  /// The visited player's nickname — what the challenge is addressed to.
  final String nickname;

  final ChallengePolicy challengePolicy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = userId;

    final relation = id == null
        ? FriendshipRelation.none
        : ref.watch(friendshipStatusProvider(id)).value ??
              FriendshipRelation.none;

    final isBlocked =
        id != null && ref.watch(blockedUserIdsProvider).contains(id);

    // A blocked player has no friend request, challenge or message to offer:
    // the server refuses all three across a block, so the header says where
    // things stand and leaves the menu, which is the way back (EG-734).
    if (isBlocked) {
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const _BlockedPill(),
          _MoreButton(
            relation: relation,
            userId: id,
            nickname: nickname,
            isBlocked: true,
          ),
        ],
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _FriendButton(relation: relation, userId: id),
        // Challenge is gated by the target's challenge-privacy setting.
        if (canChallenge(
          challengePolicy,
          isFriend: relation == FriendshipRelation.friends,
        ))
          GoldButton(
            onPressed: () => showChallengeDialog(context, nickname: nickname),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            child: Row(
              mainAxisSize: .min,
              children: [
                const Icon(Icons.grid_view_rounded, size: 16),
                const SizedBox(width: 8),
                Text(
                  context.t.user.profile.actions.challenge,
                  style: AppText.bodyStrong.copyWith(color: Palette.onPrimary),
                ),
              ],
            ),
          ),
        // A widget, not a callback: it owns the open call, the in-flight
        // spinner and the refusal when the recipient's privacy setting does not
        // admit the viewer — none of which the header should know about.
        MessageButton(userId: id),
        _MoreButton(relation: relation, userId: id, nickname: nickname),
      ],
    );
  }
}

class _FriendButton extends HookConsumerWidget {
  const _FriendButton({required this.relation, required this.userId});

  final FriendshipRelation relation;
  final int? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.actions;

    final (label, fg, bg, border) = switch (relation) {
      .none => (t.addFriend, Palette.ink, Palette.navy3, Palette.line),
      .outgoingPending => (
        t.requestSent,
        Palette.yellow,
        Palette.navy3,
        Palette.lineStrong,
      ),
      .incomingPending => (
        t.acceptRequest,
        Palette.green,
        Palette.greenFill16,
        Palette.green,
      ),
      .friends => (
        t.areFriends,
        Palette.green,
        Palette.greenFill16,
        Palette.green,
      ),
    };

    final isBusy = useState(false);

    // 'none' sends a request, an incoming request is accepted in place, an
    // outgoing one is withdrawn; 'friends' is non-actionable here (remove lives
    // in the ⋯ menu).
    Future<void> onTap() async {
      final id = userId;

      if (id == null) return;

      final notifier = ref.read(friendActionsProvider.notifier);

      await runProfileAction(context, isBusy, () async {
        switch (relation) {
          case .none:
            await notifier.sendRequest(id);
          case .incomingPending:
            await notifier.accept(id);
          case .outgoingPending:
            await notifier.cancelRequest(id);
          case .friends:
            return;
        }
      });
    }

    return GestureDetector(
      onTap: isBusy.value ? null : onTap,
      child: Opacity(
        opacity: isBusy.value ? _busyOpacity : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadii.brMd,
            border: Border.all(color: border),
          ),
          child: Text(label, style: AppText.bodyStrong.copyWith(color: fg)),
        ),
      ),
    );
  }
}

/// Says a profile is one the viewer has blocked, in place of the buttons that
/// would reach its owner.
class _BlockedPill extends StatelessWidget {
  const _BlockedPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.navy1,
        border: Border.all(color: Palette.line),
        borderRadius: AppRadii.brMd,
      ),
      child: Row(
        mainAxisSize: .min,
        spacing: 8,
        children: [
          const Icon(Icons.block, size: 16, color: Palette.inkDim),
          Text(
            context.t.user.profile.actions.blocked,
            style: AppText.bodyStrong.copyWith(color: Palette.inkDim),
          ),
        ],
      ),
    );
  }
}

class _MoreButton extends HookConsumerWidget {
  const _MoreButton({
    required this.relation,
    required this.userId,
    required this.nickname,
    this.isBlocked = false,
  });

  final FriendshipRelation relation;
  final int? userId;

  /// Whose profile it is — what a block and a report name.
  final String nickname;

  /// Whether the viewer has blocked this player: the menu then offers the way
  /// back and nothing that reaches them.
  final bool isBlocked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = userId;

    if (id == null) {
      return const _MoreBox();
    }

    final t = context.t.user.profile.actions;
    final isFollowing = ref.watch(followStatusProvider(id)).value ?? false;
    final isBusy = useState(false);

    return PopupMenuButton<String>(
      enabled: !isBusy.value,
      tooltip: '',
      position: .under,
      color: Palette.navy3,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.brMd,
        side: const BorderSide(color: Palette.line),
      ),
      itemBuilder: (context) => [
        if (!isBlocked)
          PopupMenuItem(
            value: 'follow',
            child: Row(
              mainAxisSize: .min,
              children: [
                Icon(
                  isFollowing ? Icons.favorite : Icons.favorite_border,
                  size: 16,
                  color: Palette.yellow,
                ),
                const SizedBox(width: 8),
                Text(
                  isFollowing ? t.unfollow : t.follow,
                  style: AppText.bodyStrong,
                ),
              ],
            ),
          ),
        if (relation == .friends)
          PopupMenuItem(
            value: 'remove',
            child: Row(
              mainAxisSize: .min,
              children: [
                const Icon(
                  Icons.person_remove_outlined,
                  size: 16,
                  color: Palette.red,
                ),
                const SizedBox(width: 8),
                Text(
                  t.removeFriend,
                  style: AppText.bodyStrong.copyWith(color: Palette.red),
                ),
              ],
            ),
          ),
        PopupMenuItem(
          value: 'report',
          child: Row(
            mainAxisSize: .min,
            children: [
              const Icon(Icons.flag_outlined, size: 16, color: Palette.inkDim),
              const SizedBox(width: 8),
              Text(t.report, style: AppText.bodyStrong),
            ],
          ),
        ),
        PopupMenuItem(
          value: isBlocked ? 'unblock' : 'block',
          child: Row(
            mainAxisSize: .min,
            children: [
              Icon(
                isBlocked ? Icons.lock_open_outlined : Icons.block,
                size: 16,
                color: isBlocked ? Palette.inkDim : Palette.red,
              ),
              const SizedBox(width: 8),
              Text(
                isBlocked ? t.unblock : t.block,
                style: AppText.bodyStrong.copyWith(
                  color: isBlocked ? Palette.ink : Palette.red,
                ),
              ),
            ],
          ),
        ),
      ],
      onSelected: (value) async {
        final follow = ref.read(followActionsProvider.notifier);
        final friends = ref.read(friendActionsProvider.notifier);
        final blocks = ref.read(blockActionsProvider.notifier);
        final messenger = ScaffoldMessenger.of(context);
        final block = context.t.user.profile.block;

        if (value == 'report') {
          await showReportPlayerDialog(context, nickname: nickname);

          return;
        }

        // Asked first: a block ends a friendship, and the menu is one slip of
        // the finger away from it.
        if (value == 'block') {
          final isConfirmed = await showBlockPlayerDialog(
            context,
            nickname: nickname,
          );

          if (!isConfirmed || !context.mounted) return;
        }

        await runProfileAction(context, isBusy, () async {
          switch (value) {
            case 'follow':
              await (isFollowing ? follow.unfollow(id) : follow.follow(id));
            case 'remove':
              await friends.remove(id);
            case 'block':
              await blocks.block(id);

              messenger.showSnackBar(
                SnackBar(content: Text(block.done(nickname: nickname))),
              );
            case 'unblock':
              await blocks.unblock(id);

              messenger.showSnackBar(
                SnackBar(content: Text(block.undone(nickname: nickname))),
              );
          }
        });
      },
      child: const _MoreBox(),
    );
  }
}

/// How much a button dims while its request is in flight.
const double _busyOpacity = 0.6;

/// Runs one profile mutation, holding the button busy for its duration and
/// saying so when it fails.
///
/// Every one of these used to be fired and forgotten — `notifier.follow(id)`
/// with no `await` and no `catch`. A 401 or a 500 left the button exactly as it
/// was, so a refusal was indistinguishable from success, and a second tap while
/// the first was still in the air sent a second request.
Future<void> runProfileAction(
  BuildContext context,
  ValueNotifier<bool> isBusy,
  Future<void> Function() action,
) async {
  if (isBusy.value) return;

  isBusy.value = true;

  try {
    await action();
  } catch (_) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.t.user.profile.actions.actionFailed)),
    );
  } finally {
    if (context.mounted) isBusy.value = false;
  }
}

class _MoreBox extends StatelessWidget {
  const _MoreBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: .center,
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Text(
        '⋯',
        style: AppText.body.copyWith(fontSize: 18, color: Palette.inkDim),
      ),
    );
  }
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.user});

  final ProfileUser user;

  @override
  Widget build(BuildContext context) {
    final stats = <(Widget, String)>[
      (
        _StatValue(text: _thousands(user.games)),
        context.t.user.profile.stats.gamesPlayed,
      ),
      (
        _StatValue(text: user.timePlayed ?? unknownStat),
        context.t.user.profile.stats.spentPlaying,
      ),
      (
        _StatValue(text: user.completed),
        context.t.user.profile.stats.gamesCompleted,
      ),
      (
        CoinAmount(
          amount: _thousands(user.earned),
          size: 15,
          style: AppText.display.copyWith(fontSize: 21, color: Palette.yellow),
        ),
        context.t.user.profile.stats.totalWinnings,
      ),
      (
        _StatValue(text: _thousands(user.followers)),
        context.t.user.profile.stats.followers,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.isNarrowerThan(Breakpoints.tinyPhone)
            ? 2
            : constraints.isNarrowerThan(Breakpoints.tablet)
            ? 3
            : 5;

        final rows = stats
            .slices(columns)
            .map(
              (slice) => Row(
                children: List.generate(
                  columns,
                  (c) => <Widget>[
                    if (c > 0)
                      const SizedBox(
                        width: 1,
                        child: ColoredBox(color: Palette.line),
                      ),
                    Expanded(
                      child: c < slice.length
                          ? _StatCell(value: slice[c].$1, label: slice[c].$2)
                          : const ColoredBox(color: Palette.navy2),
                    ),
                  ],
                ).expand((cells) => cells).toList(),
              ),
            )
            .toList();

        return Container(
          clipBehavior: .antiAlias,
          decoration: BoxDecoration(
            borderRadius: AppRadii.brLg,
            border: Border.all(color: Palette.line),
          ),
          child: IntrinsicHeight(
            child: Column(
              children: rows.indexed
                  .expand(
                    (entry) => [
                      if (entry.$1 > 0)
                        const SizedBox(
                          height: 1,
                          child: ColoredBox(color: Palette.line),
                        ),
                      entry.$2,
                    ],
                  )
                  .toList(),
            ),
          ),
        );
      },
    );
  }

  /// A figure the page does not have is a dash, not a number.
  ///
  /// The five tiles resolve at different moments and any of them can fail, so
  /// there is no single "loading" for the strip to show — and a plausible
  /// number in a 21px numeral is read as fact. Loading and failure are the same
  /// statement here: this page does not know.
  static String _thousands(int? value) {
    if (value == null) return unknownStat;

    final digits = value.toString();
    final buffer = StringBuffer();

    for (final (i, digit) in digits.split('').indexed) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');

      buffer.write(digit);
    }

    return buffer.toString();
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.value, required this.label});

  final Widget value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Palette.navy2,
      padding: const EdgeInsets.fromLTRB(20, 11, 20, 11),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          value,
          const SizedBox(height: 5),
          Text(
            label.toUpperCase(),
            style: AppText.label.copyWith(fontSize: 10.5, letterSpacing: .5),
          ),
        ],
      ),
    );
  }
}

class _StatValue extends StatelessWidget {
  const _StatValue({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppText.display.copyWith(fontSize: 21));
  }
}

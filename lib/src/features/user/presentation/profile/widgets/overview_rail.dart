import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_card.dart';

/// The "About me" rail card: real name, member metadata, bio and social links.
class AboutCard extends StatelessWidget {
  const AboutCard({super.key, required this.user, required this.isOwn});

  final ProfileUser user;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    return PfCard(
      title: context.t.user.profile.overview.aboutMe,
      action: isOwn
          ? PfCardLink(label: context.t.user.profile.actions.edit, onTap: () {})
          : null,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(user.realName, style: AppText.actionStrong),
          const SizedBox(height: 3),
          Text(
            context.t.user.profile.overview.aboutMeta(
              country: user.country,
              member: user.member,
            ),
            style: AppText.caption,
          ),
          const SizedBox(height: 12),
          Text(
            user.about,
            style: AppText.body.copyWith(height: 1.55, color: Palette.inkDim),
          ),
          if (user.socials.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...user.socials.expand(
              (social) => [
                _SocialRow(social: social),
                const SizedBox(height: 7),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SocialRow extends StatelessWidget {
  const _SocialRow({required this.social});

  final ProfileSocial social;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        children: [
          Icon(_icon(social.kind), size: 15, color: Palette.yellow),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              social.handle,
              overflow: .ellipsis,
              style: AppText.captionMedium,
            ),
          ),
        ],
      ),
    );
  }

  IconData _icon(ProfileSocialKind kind) => switch (kind) {
    .twitch => Icons.videogame_asset_outlined,
    .youtube => Icons.play_circle_outline,
    .x => Icons.alternate_email,
    .discord => Icons.forum_outlined,
  };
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
          ? Text(
              context.t.user.profile.overview.noFriends,
              style: AppText.bodyBold.copyWith(color: Palette.inkDim),
            )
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
              TileAvatar(name: friend.nickname, size: 46),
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

/// The "Latest activity" rail card: a list of dated events with a green delta.
class ActivityCard extends StatelessWidget {
  const ActivityCard({super.key});

  @override
  Widget build(BuildContext context) {
    return PfCard(
      isPadded: false,
      title: context.t.user.profile.overview.latestActivity,
      child: Column(
        children: activityItems.indexed
            .map(
              (entry) => _ActivityRow(
                item: entry.$2,
                hasDivider: entry.$1 < activityItems.length - 1,
              ),
            )
            .toList(),
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item, required this.hasDivider});

  final ActivityItem item;
  final bool hasDivider;

  @override
  Widget build(BuildContext context) {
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
              item.date,
              style: AppText.captionMedium.copyWith(fontSize: 12),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              item.text,
              style: AppText.body.copyWith(fontSize: 13.5, height: 1.45),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            item.delta,
            style: AppText.bodyStrong.copyWith(
              fontSize: 13.5,
              color: Palette.green,
            ),
          ),
        ],
      ),
    );
  }
}

/// The own-profile "Upcoming challenges" gold card: a count header with a
/// collapse/expand control and accept/decline rows.
class ChallengesCard extends HookWidget {
  const ChallengesCard({super.key});

  @override
  Widget build(BuildContext context) {
    final remaining = useState(challenges);
    final isExpanded = useState(false);
    final items = remaining.value;

    if (items.isEmpty) return const SizedBox.shrink();

    final visible = isExpanded.value ? items : items.take(1).toList();

    void remove(Challenge c) =>
        remaining.value = items.where((x) => x != c).toList();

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
            (entry) => _ChallengeItem(
              challenge: entry.$2,
              hasDivider: entry.$1 > 0,
              onAccept: () => remove(entry.$2),
              onDecline: () => remove(entry.$2),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeItem extends StatelessWidget {
  const _ChallengeItem({
    required this.challenge,
    required this.hasDivider,
    required this.onAccept,
    required this.onDecline,
  });

  final Challenge challenge;
  final bool hasDivider;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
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
              opponent: challenge.opponent,
              rating: challenge.rating,
            ),
            style: AppText.body.copyWith(
              fontSize: 13.5,
              color: Palette.onPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${challenge.mode} · ${challenge.timeControl}',
                  style: AppText.bodyStrong.copyWith(
                    fontSize: 14.5,
                    color: Palette.onPrimary,
                  ),
                ),
              ),
              CoinAmount(
                amount: '${challenge.stake}',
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
                  onTap: onAccept,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ChallengeButton(
                  label: context.t.user.profile.actions.decline,
                  color: Palette.red,
                  onTap: onDecline,
                ),
              ),
            ],
          ),
        ],
      ),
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
class ReferralCard extends StatelessWidget {
  const ReferralCard({super.key});

  @override
  Widget build(BuildContext context) {
    return PfCard(
      isPadded: false,
      title: context.t.user.profile.overview.referrals,
      action: PfCardLink(
        label: context.t.user.profile.actions.open,
        onTap: () {},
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
                _RefStat(
                  value: '24',
                  label: context.t.user.profile.overview.refInvited,
                  color: Palette.ink,
                ),
                const _Divider(),
                _RefStat(
                  value: '7',
                  label: context.t.user.profile.overview.refActive,
                  color: Palette.green,
                ),
                const _Divider(),
                _RefStat(
                  value: '\$35',
                  label: context.t.user.profile.overview.refEarned,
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
                  context.t.user.profile.overview.refBlurb,
                  style: AppText.bodyDim.copyWith(fontSize: 13.5),
                ),
                const SizedBox(height: 12),
                GoldButton(
                  onPressed: () {},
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

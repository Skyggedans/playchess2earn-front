import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/messages/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_view_data.dart';

/// The Friends tab: incoming requests (own), the friends list with search and
/// sort, and a rail (mutual friends for visitors, plus static info cards).
class FriendsTab extends StatelessWidget {
  const FriendsTab({
    super.key,
    required this.user,
    required this.userId,
    required this.isOwn,
  });

  final ProfileUser user;
  final int? userId;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    final id = userId;

    if (id == null) {
      return _Status(child: Text(context.t.user.profile.friends.signInPrompt));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.isNarrowerThan(Breakpoints.laptop);

        // Each column is headed by a card that draws nothing when it has
        // nothing to say, so the gap below those two belongs to them rather
        // than to the column: a spacer written here would survive the card it
        // follows and start one column 18px below the other (EG-665).
        final main = Column(
          crossAxisAlignment: .stretch,
          children: [
            if (isOwn) const _RequestsCard(),
            _FriendsListCard(userId: id, ownerName: user.name, isOwn: isOwn),
          ],
        );

        final rail = Column(
          crossAxisAlignment: .stretch,
          children: [
            if (!isOwn) _MutualCard(userId: id),
            const _HowFriendsWork(),
            if (isOwn) ...[const SizedBox(height: 18), const _GrowCircle()],
          ],
        );

        if (isStacked) {
          return Column(
            crossAxisAlignment: .stretch,
            children: [main, const SizedBox(height: 18), rail],
          );
        }

        return Row(
          crossAxisAlignment: .start,
          children: [
            Expanded(child: main),
            const SizedBox(width: 22),
            SizedBox(width: 320, child: rail),
          ],
        );
      },
    );
  }
}

// ---- incoming requests (own) ------------------------------------------------

class _RequestsCard extends ConsumerWidget {
  const _RequestsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(friendRequestsProvider);
    final requests = async.value ?? const <FriendRequest>[];

    if (requests.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: PfCard(
        isPadded: false,
        title: context.t.user.profile.friends.requests,
        action: _CountPill(count: requests.length),
        child: Column(
          children: [for (final r in requests) _RequestRow(request: r)],
        ),
      ),
    );
  }
}

class _RequestRow extends ConsumerWidget {
  const _RequestRow({required this.request});

  final FriendRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          TileAvatar(
            name: request.nickname,
            imageUrl: request.avatarUrl,
            size: 44,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        request.nickname,
                        overflow: .ellipsis,
                        style: AppText.bodyStrong.copyWith(fontSize: 14.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Pill(child: Text('${request.rating}')),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  context.t.user.profile.friends.wantsToBeFriends(
                    ago: _ago(context, request.createdAt),
                  ),
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GoldButton(
            onPressed: () =>
                ref.read(friendActionsProvider.notifier).accept(request.userId),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              context.t.user.profile.actions.accept,
              style: AppText.captionStrong.copyWith(color: Palette.onPrimary),
            ),
          ),
          const SizedBox(width: 8),
          GhostButton(
            onPressed: () => ref
                .read(friendActionsProvider.notifier)
                .decline(request.userId),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              context.t.user.profile.actions.decline,
              style: AppText.captionStrong,
            ),
          ),
        ],
      ),
    );
  }
}

// ---- friends list -----------------------------------------------------------

enum _Sort { status, rating }

class _FriendsListCard extends HookConsumerWidget {
  const _FriendsListCard({
    required this.userId,
    required this.ownerName,
    required this.isOwn,
  });

  final int userId;
  final String ownerName;
  final bool isOwn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(friendsProvider(userId));
    final query = useState('');
    final sort = useState(_Sort.status);

    final title = isOwn
        ? context.t.user.profile.friends.yourFriends
        : context.t.user.profile.friends.theirFriends(name: ownerName);

    return async.when(
      loading: () => PfCard(
        title: title,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: _Spinner()),
        ),
      ),
      error: (_, _) => PfCard(
        title: title,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Center(
            child: Text(
              context.t.user.profile.friends.cantLoad,
              style: AppText.bodyBold.copyWith(color: Palette.inkDim),
            ),
          ),
        ),
      ),
      data: (all) {
        final online = all.where((f) => f.presence != .offline).length;
        final q = query.value.trim().toLowerCase();

        final list = all
            .where((f) => q.isEmpty || f.nickname.toLowerCase().contains(q))
            .toList();

        list.sort(
          (a, b) => sort.value == _Sort.status
              ? _rank(a.presence) - _rank(b.presence)
              : b.rating - a.rating,
        );

        return PfCard(
          isPadded: false,
          title: title,
          action: _SortLink(
            sort: sort.value,
            onTap: () => sort.value = sort.value == _Sort.status
                ? _Sort.rating
                : _Sort.status,
          ),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _SearchField(onChanged: (v) => query.value = v),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      context.t.user.profile.friends.countOnline(
                        count: all.length,
                        online: online,
                      ),
                      style: AppText.captionMedium,
                    ),
                  ],
                ),
              ),
              if (list.isEmpty)
                EmptyState.line(context.t.user.profile.friends.nobodyFound)
              else
                for (final f in list) _FriendRow(friend: f, isOwn: isOwn),
            ],
          ),
        );
      },
    );
  }
}

class _FriendRow extends StatelessWidget {
  const _FriendRow({required this.friend, required this.isOwn});

  final Friend friend;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Four controls do not fit one line on a phone, so the actions move
          // under the identity — the way PfCard already stacks its own header
          // action below `smallPhone`.
          final isStacked = constraints.isNarrowerThan(Breakpoints.smallPhone);

          if (isStacked) {
            return Column(
              crossAxisAlignment: .start,
              children: [
                _FriendIdentity(friend: friend),
                const SizedBox(height: 10),
                _FriendActions(friend: friend, isOwn: isOwn, isCompact: true),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: _FriendIdentity(friend: friend)),
              const SizedBox(width: 10),
              _FriendActions(friend: friend, isOwn: isOwn, isCompact: false),
            ],
          );
        },
      ),
    );
  }
}

/// Avatar, nickname (a link to the profile), the mutual tag and the rating /
/// presence line.
class _FriendIdentity extends StatelessWidget {
  const _FriendIdentity({required this.friend});

  final Friend friend;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _PresenceAvatar(
          name: friend.nickname,
          imageUrl: friend.avatarUrl,
          presence: friend.presence,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: ProfileLink(
                      nickname: friend.nickname,
                      child: Text(
                        friend.nickname,
                        overflow: .ellipsis,
                        style: AppText.bodyStrong.copyWith(fontSize: 14.5),
                      ),
                    ),
                  ),
                  if (friend.title != null) ...[
                    const SizedBox(width: 7),
                    TitleBadge(friend.title!),
                  ],
                  if (friend.isMutual) ...[
                    const SizedBox(width: 8),
                    const _MutualTag(),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                context.t.user.profile.friends.subtitle(
                  rating: friend.rating,
                  presence: _presenceLabel(context, friend.presence),
                ),
                style: AppText.caption.copyWith(fontSize: 12.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What the row offers: challenge them, write to them, open their profile, and
/// — on one's own list — drop them.
///
/// Challenge and the message button are the header's own controls
/// (`showChallengeDialog`, `MessageButton`), which is why neither the dialog
/// nor the open-thread call is re-implemented here. A `Wrap` rather than a
/// `Row` so the cluster folds instead of overflowing at an awkward width.
class _FriendActions extends ConsumerWidget {
  const _FriendActions({
    required this.friend,
    required this.isOwn,
    required this.isCompact,
  });

  final Friend friend;
  final bool isOwn;
  final bool isCompact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: .center,
      children: [
        // Gated on the friend's own policy, not the profile owner's. On one's
        // own list every row is a friend; on somebody else's, only `isMutual`
        // says the viewer is one too.
        if (canChallenge(
          friend.challengePolicy,
          isFriend: isOwn || friend.isMutual,
        ))
          GoldButton(
            key: E2eKeys.friendRowChallenge(friend.nickname),
            onPressed: () =>
                showChallengeDialog(context, nickname: friend.nickname),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            child: Row(
              mainAxisSize: .min,
              children: [
                const Icon(Icons.grid_view_rounded, size: 14),
                if (!isCompact) ...[
                  const SizedBox(width: 7),
                  Text(
                    context.t.user.profile.actions.challenge,
                    style: AppText.captionStrong.copyWith(
                      fontSize: 12.5,
                      color: Palette.onPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        MessageButton(
          key: E2eKeys.friendRowMessage(friend.nickname),
          userId: friend.id,
          isCompact: true,
        ),
        GhostButton(
          onPressed: () => openUserProfile(context, friend.nickname),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Text(
            context.t.user.profile.actions.view,
            style: AppText.captionStrong.copyWith(fontSize: 12.5),
          ),
        ),
        if (isOwn)
          _RemoveButton(
            onConfirm: () =>
                ref.read(friendActionsProvider.notifier).remove(friend.id),
          ),
      ],
    );
  }
}

// ---- rail -------------------------------------------------------------------

class _MutualCard extends ConsumerWidget {
  const _MutualCard({required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mutual =
        (ref.watch(friendsProvider(userId)).value ?? const <Friend>[])
            .where((f) => f.isMutual)
            .take(8)
            .toList();

    if (mutual.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: PfCard(
        title: context.t.user.profile.friends.mutualTitle,
        child: GridView.count(
          crossAxisCount: 4,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.82,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final f in mutual)
              Column(
                mainAxisSize: .min,
                children: [
                  _PresenceAvatar(
                    name: f.nickname,
                    imageUrl: f.avatarUrl,
                    presence: f.presence,
                    size: 46,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    f.nickname,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: AppText.captionMedium.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _HowFriendsWork extends StatelessWidget {
  const _HowFriendsWork();

  @override
  Widget build(BuildContext context) {
    final friends = context.t.user.profile.friends;

    final points = [
      friends.howPoint1,
      friends.howPoint2,
      friends.howPoint3,
      friends.howPoint4,
    ];

    return PfCard(
      title: friends.howTitle,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          for (final p in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: .start,
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: Palette.green,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      p,
                      style: AppText.caption.copyWith(
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GrowCircle extends StatelessWidget {
  const _GrowCircle();

  @override
  Widget build(BuildContext context) {
    return PfCard(
      title: context.t.user.profile.friends.growTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(
            context.t.user.profile.friends.growBody,
            style: AppText.bodyDim.copyWith(fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}

// ---- small parts ------------------------------------------------------------

int _rank(FriendPresence p) => switch (p) {
  .playing => 0,
  .online => 1,
  .offline => 2,
};

String _presenceLabel(BuildContext context, FriendPresence p) {
  final friends = context.t.user.profile.friends;

  return switch (p) {
    .playing => friends.presencePlaying,
    .online => friends.presenceOnline,
    .offline => friends.presenceOffline,
  };
}

Color _presenceColor(FriendPresence p) => switch (p) {
  .playing => Palette.yellow,
  .online => Palette.green,
  .offline => Palette.inkFaint,
};

String _ago(BuildContext context, DateTime t) {
  final friends = context.t.user.profile.friends;

  final d = DateTime.now().difference(t);

  if (d.inMinutes < 1) return friends.agoJustNow;

  if (d.inHours < 1) return friends.agoMinutes(minutes: d.inMinutes);

  if (d.inDays < 1) return friends.agoHours(hours: d.inHours);

  return friends.agoDays(days: d.inDays);
}

class _PresenceAvatar extends StatelessWidget {
  const _PresenceAvatar({
    required this.name,
    required this.presence,
    this.imageUrl,
    this.size = 42,
  });

  final String name;
  final String? imageUrl;
  final FriendPresence presence;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: .none,
      children: [
        TileAvatar(name: name, imageUrl: imageUrl, size: size),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: _presenceColor(presence),
              shape: .circle,
              border: Border.all(color: Palette.navy2, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _MutualTag extends StatelessWidget {
  const _MutualTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: const BoxDecoration(
        color: Palette.blueFill16,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        context.t.user.profile.friends.mutualTag,
        style: AppText.pill.copyWith(color: Palette.blueBright),
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: const BoxDecoration(
        color: Palette.redFill16,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        '$count',
        style: AppText.bodyStrong.copyWith(fontSize: 12, color: Palette.red),
      ),
    );
  }
}

class _SortLink extends StatelessWidget {
  const _SortLink({required this.sort, required this.onTap});

  final _Sort sort;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PfCardLink(
      label: context.t.user.profile.friends.sort(
        mode: sort == _Sort.status
            ? context.t.user.profile.friends.sortOnlineFirst
            : context.t.user.profile.friends.sortRating,
      ),
      onTap: onTap,
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      style: AppText.body,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Palette.navy1,
        hintText: context.t.user.profile.friends.searchHint,
        hintStyle: AppText.body.copyWith(color: Palette.inkFaint),
        prefixIcon: const Icon(Icons.search, size: 18, color: Palette.inkFaint),
        contentPadding: const EdgeInsets.symmetric(vertical: 11),
        border: OutlineInputBorder(
          borderRadius: AppRadii.brMd,
          borderSide: const BorderSide(color: Palette.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.brMd,
          borderSide: const BorderSide(color: Palette.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.brMd,
          borderSide: const BorderSide(color: Palette.lineStrong),
        ),
      ),
    );
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.onConfirm});

  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return GhostButton(
      onPressed: () async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Palette.navy2,
            title: Text(
              context.t.user.profile.friends.removeTitle,
              style: const TextStyle(color: Palette.ink),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(context.t.user.profile.actions.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  context.t.user.profile.actions.remove,
                  style: const TextStyle(color: Palette.red),
                ),
              ),
            ],
          ),
        );

        if (ok ?? false) onConfirm();
      },
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      child: const Icon(Icons.person_remove_outlined, size: 15),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 26,
      height: 26,
      child: CircularProgressIndicator(strokeWidth: 2.4, color: Palette.yellow),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: DefaultTextStyle.merge(
          style: AppText.bodyBold.copyWith(color: Palette.inkDim),
          child: child,
        ),
      ),
    );
  }
}

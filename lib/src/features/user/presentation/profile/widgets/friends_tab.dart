import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_card.dart';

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
      return const _Status(child: Text('Sign in to see friends.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.maxWidth <= 980;

        final main = Column(
          crossAxisAlignment: .stretch,
          children: [
            if (isOwn) ...[const _RequestsCard(), const SizedBox(height: 18)],
            _FriendsListCard(userId: id, ownerName: user.name, isOwn: isOwn),
          ],
        );

        final rail = Column(
          crossAxisAlignment: .stretch,
          children: [
            if (!isOwn) ...[
              _MutualCard(userId: id),
              const SizedBox(height: 18),
            ],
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

    return PfCard(
      isPadded: false,
      title: 'Friend requests',
      action: _CountPill(count: requests.length),
      child: Column(
        children: [for (final r in requests) _RequestRow(request: r)],
      ),
    );
  }
}

class _RequestRow extends ConsumerWidget {
  const _RequestRow({required this.request});

  final FriendRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(friendActionsProvider.notifier);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          TileAvatar(name: request.nickname, size: 44),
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
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Palette.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Pill(child: Text('${request.rating}')),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Wants to be friends · ${_ago(request.createdAt)}',
                  style: const TextStyle(fontSize: 13, color: Palette.inkDim),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GoldButton(
            onPressed: () => actions.accept(request.userId),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: const Text('Accept', style: TextStyle(fontSize: 13)),
          ),
          const SizedBox(width: 8),
          GhostButton(
            onPressed: () => actions.decline(request.userId),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: const Text('Decline', style: TextStyle(fontSize: 13)),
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

    final title = isOwn ? 'Your friends' : "$ownerName's friends";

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
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Center(
            child: Text(
              "Couldn't load friends",
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Palette.inkDim,
              ),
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
                      '${all.length} · $online online',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Palette.inkDim,
                      ),
                    ),
                  ],
                ),
              ),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Nobody found',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Palette.inkDim,
                      ),
                    ),
                  ),
                )
              else
                for (final f in list) _FriendRow(friend: f, isOwn: isOwn),
            ],
          ),
        );
      },
    );
  }
}

class _FriendRow extends ConsumerWidget {
  const _FriendRow({required this.friend, required this.isOwn});

  final Friend friend;
  final bool isOwn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          _PresenceAvatar(name: friend.nickname, presence: friend.presence),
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
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Palette.ink,
                          ),
                        ),
                      ),
                    ),
                    if (friend.isMutual) ...[
                      const SizedBox(width: 8),
                      const _MutualTag(),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${friend.rating} · ${_presenceLabel(friend.presence)}',
                  style: const TextStyle(fontSize: 12.5, color: Palette.inkDim),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GhostButton(
            onPressed: () => openUserProfile(context, friend.nickname),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            child: const Text('View', style: TextStyle(fontSize: 12.5)),
          ),
          if (isOwn) ...[
            const SizedBox(width: 8),
            _RemoveButton(
              onConfirm: () =>
                  ref.read(friendActionsProvider.notifier).remove(friend.id),
            ),
          ],
        ],
      ),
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

    return PfCard(
      title: 'Mutual friends',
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
                  presence: f.presence,
                  size: 46,
                ),
                const SizedBox(height: 6),
                Text(
                  f.nickname,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Palette.inkDim,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _HowFriendsWork extends StatelessWidget {
  const _HowFriendsWork();

  static const _points = [
    'Friends see each other in the lobby and get one-tap rematch invites.',
    'Online status is shared with friends only.',
    'Declining a request is silent.',
    'Friend challenges can be casual even in money pools.',
  ];

  @override
  Widget build(BuildContext context) {
    return PfCard(
      title: 'How friends work',
      child: Column(
        crossAxisAlignment: .start,
        children: [
          for (final p in _points)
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
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: Palette.inkDim,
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
      title: 'Grow your circle',
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          const Text(
            'Players you’ve met over the board make the best friends. Open a '
            'profile from a game or the lobby and send a request.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: Palette.inkDim,
            ),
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

String _presenceLabel(FriendPresence p) => switch (p) {
  .playing => 'Playing',
  .online => 'Online',
  .offline => 'Offline',
};

Color _presenceColor(FriendPresence p) => switch (p) {
  .playing => Palette.yellow,
  .online => Palette.green,
  .offline => Palette.inkFaint,
};

String _ago(DateTime t) {
  final d = DateTime.now().difference(t);

  if (d.inMinutes < 1) return 'just now';

  if (d.inHours < 1) return '${d.inMinutes}m ago';

  if (d.inDays < 1) return '${d.inHours}h ago';

  return '${d.inDays}d ago';
}

class _PresenceAvatar extends StatelessWidget {
  const _PresenceAvatar({
    required this.name,
    required this.presence,
    this.size = 42,
  });

  final String name;
  final FriendPresence presence;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: .none,
      children: [
        TileAvatar(name: name, size: size),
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
      child: const Text(
        'mutual',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Palette.blueBright,
        ),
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
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: Palette.red,
        ),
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
      label: 'Sort: ${sort == _Sort.status ? 'online first' : 'rating'} ⇅',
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
      style: const TextStyle(fontSize: 14, color: Palette.ink),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Palette.navy1,
        hintText: 'Search friends…',
        hintStyle: const TextStyle(color: Palette.inkFaint),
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
            title: const Text(
              'Remove friend?',
              style: TextStyle(color: Palette.ink),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  'Remove',
                  style: TextStyle(color: Palette.red),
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
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Palette.inkDim,
          ),
          child: child,
        ),
      ),
    );
  }
}

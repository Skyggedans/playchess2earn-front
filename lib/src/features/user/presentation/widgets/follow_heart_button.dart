import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/user/application/follow_provider.dart';

/// A heart toggle that follows / unfollows [userId], styled after the design's
/// `.ac-icon` square: navy with an outlined grey heart when not following,
/// pink-tinted with a filled pink heart when following. Optimistic: it flips
/// immediately on tap and reverts if the request fails. Seed the initial state
/// with [isInitiallyFollowing] (e.g. from a leaderboard row) to skip a per-row
/// status fetch.
class FollowHeartButton extends HookConsumerWidget {
  const FollowHeartButton({
    super.key,
    required this.userId,
    required this.isInitiallyFollowing,
    this.isRowHovered = true,
    this.size = 16,
  });

  final int userId;
  final bool isInitiallyFollowing;

  /// Whether the enclosing row is hovered. Mirrors the design's `.ac-icon`
  /// reveal: while not following, the heart stays hidden until the row is
  /// hovered; a followed player's heart is always visible. Defaults to true
  /// (always visible) for rows that do not track hover — and it is ignored
  /// altogether where the host cannot hover at all, see [build].
  final bool isRowHovered;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final optimistic = useState<bool?>(null);
    final isHovered = useState(false);
    final hasHover = useHasHover();

    // Hands the row back to the server once it has caught up. The effect fires
    // only when the seed *changes*, so a tap still shows instantly while the
    // request is in flight; what it prevents is an optimistic value outliving
    // the truth — an unfollow performed on another screen used to leave this
    // heart pink for the life of the page.
    useEffect(() {
      optimistic.value = null;

      return null;
    }, [isInitiallyFollowing]);

    final isFollowing = optimistic.value ?? isInitiallyFollowing;
    final actions = context.t.user.profile.actions;

    Future<void> toggle() async {
      final next = !isFollowing;

      optimistic.value = next;

      final notifier = ref.read(followActionsProvider.notifier);

      try {
        if (next) {
          await notifier.follow(userId);
        } else {
          await notifier.unfollow(userId);
        }
      } catch (_) {
        optimistic.value = !next;
      }
    }

    final (background, border) = isFollowing
        ? (Palette.heartPinkFill, Palette.heartPinkBorder)
        : isHovered.value
        ? (Palette.navy4, Palette.lineStrong)
        : (Palette.navy1, Palette.line);

    // A reveal is only a reveal where there is a pointer to reveal it with. On
    // a touch device nothing ever enters the row, so the heart used to sit at
    // opacity 0 behind the IgnorePointer below with no gesture left to follow
    // the player by — unreachable on every tablet wide enough for the table
    // (EG-127). Where the host cannot hover, the reveal is simply on.
    final isShown = isFollowing || isRowHovered || !hasHover;

    return IgnorePointer(
      ignoring: !isShown,
      child: AnimatedOpacity(
        opacity: isShown ? 1 : 0,
        duration: const Duration(milliseconds: 140),
        child: Tooltip(
          message: isFollowing ? actions.unfollow : actions.follow,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => isHovered.value = true,
            onExit: (_) => isHovered.value = false,
            child: GestureDetector(
              onTap: toggle,
              child: Container(
                width: 34,
                height: 34,
                alignment: .center,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: AppRadii.brSm,
                  border: Border.all(color: border),
                ),
                child: Icon(
                  isFollowing ? Icons.favorite : Icons.favorite_border,
                  size: size,
                  color: isFollowing || isHovered.value
                      ? Palette.heartPink
                      : Palette.inkDim,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/chat/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// The featured board's spectators' room, inlined on the hub.
///
/// It is literally the room the game page opens for a spectator, so a line
/// posted here lands there and vice versa — the hub is not a second, quieter
/// chat. Reading is public; posting needs an account, which is what the hint
/// under the timeline says rather than a disabled-looking input.
class FeaturedChat extends ConsumerWidget {
  const FeaturedChat({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.chat.disabled;
    final user = ref.watch(currentUserProvider);
    final mute = user.value?.mute;

    // Nobody known yet counts as a guest. The alternative — waiting for the
    // session to resolve before deciding — offers a live input to someone who
    // may not be able to post, and a field that fails on send is worse than a
    // line of copy that corrects itself a frame later.
    final isGuest = user.value == null;

    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: AppRadii.brMd,
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          const _Header(),
          Container(height: 1, color: Palette.line),
          ChatConversation(
            room: ChatRoom.spectators(_gameId),
            // The hub is one long scrolling page, so the timeline has to size to
            // its content: `isFilling` puts an `Expanded` inside an unbounded
            // parent, which throws. False also caps it at the mockup's height.
            isFilling: false,
            disabledHint: switch (mute) {
              final mute? =>
                mute.until == null
                    ? t.mutedPermanently
                    : t.muted(
                        until: mute.until!
                            .toLocal()
                            .toString()
                            .split('.')
                            .first,
                      ),
              _ when isGuest => t.signIn,
              _ => null,
            },
          ),
        ],
      ),
    );
  }
}

/// `ftf-head` — the pulsing live marker and the room's name.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: Palette.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(context.t.watch.featured.chatTitle, style: AppText.bodyBold),
        ],
      ),
    );
  }
}

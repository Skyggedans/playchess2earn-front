import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_preview.dart';

/// How long the pointer has to rest before the card appears.
///
/// Without it, running the pointer down the table flashes a card per row. Long
/// enough to mean "I stopped on this one", short enough not to feel broken.
const _hoverDelay = Duration(milliseconds: 320);

/// A read-only preview of [player], shown while the pointer rests on [child].
///
/// Deliberately carries no actions. The row already has Follow and Challenge,
/// and the nickname already links to the profile — putting buttons in a card
/// that vanishes when the pointer leaves would make them a target you have to
/// chase. Pointer-driven, so it never appears on touch, where the detail panel
/// is the equivalent surface.
class PlayerHoverCard extends HookWidget {
  const PlayerHoverCard({super.key, required this.player, required this.child});

  final Player player;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final controller = useOverlayPortalController();
    final timer = useRef<Timer?>(null);

    useEffect(
      () =>
          () => timer.value?.cancel(),
      const [],
    );

    return MouseRegion(
      onEnter: (_) {
        timer.value?.cancel();
        timer.value = Timer(_hoverDelay, controller.show);
      },
      onExit: (_) {
        timer.value?.cancel();
        controller.hide();
      },
      child: RawFlexDropDown(
        controller: controller,
        targetAnchor: Alignment.bottomLeft,
        offset: const Offset(0, 8),
        buttonBuilder: (context, _) => child,
        menuBuilder: (context, _) => _HoverCardBody(player: player),
      ),
    );
  }
}

class _HoverCardBody extends StatelessWidget {
  const _HoverCardBody({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    // The overlay sits outside the page's Material, so text would render with
    // the default debug underline without one of its own.
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 300,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Palette.navy3,
          borderRadius: AppRadii.brLg,
          border: Border.all(color: Palette.line),
          boxShadow: surfaceShadow,
        ),
        child: PlayerPreview(player: player),
      ),
    );
  }
}

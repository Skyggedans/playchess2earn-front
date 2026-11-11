import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The phone's primary navigation: five destinations along the bottom edge.
///
/// The mockups draw this on every phone screen and the app had it on none —
/// navigation lived entirely behind a burger, which is a menu you have to know
/// is there. The burger stays for what does not fit here (puzzles, settings);
/// this is the set the mockup calls primary.
///
/// Not a Material [NavigationBar]: that one insists on its own 80px height,
/// indicator pill and label behaviour, and the mockup is a flat 8px-padded
/// strip with a gold active state. Overriding all of that costs more than
/// drawing the strip.
class MainTabBar extends ConsumerWidget {
  const MainTabBar({super.key, required this._location});

  /// The router's current path, so a tab can tell whether it is the one open.
  final String _location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menu = context.t.shell.mainMenu;

    final tabs = <(String, IconData, String, bool)>[
      ('/', Icons.play_arrow_rounded, menu.play, _location == '/'),
      ('/watch', Icons.visibility_outlined, menu.watch, _location == '/watch'),
      (
        const TournamentsRoute().location,
        Icons.emoji_events_outlined,
        menu.tournaments,
        _location.startsWith('/tournament'),
      ),
      (
        const PlayersRoute().location,
        Icons.people_outline_rounded,
        menu.players,
        _location == '/players',
      ),
      (
        const MyProfileRoute().location,
        Icons.person_outline_rounded,
        menu.profile,
        _location.startsWith('/profile'),
      ),
    ];

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Palette.navy1,
        border: Border(top: BorderSide(color: Palette.lineStrong)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              for (final (location, icon, label, isActive) in tabs)
                Expanded(
                  child: _Tab(
                    icon: icon,
                    label: label,
                    isActive: isActive,
                    onTap: () => context.go(location),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this._icon,
    required this._label,
    required this._isActive,
    required this._onTap,
  });

  final IconData _icon;
  final String _label;
  final bool _isActive;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final color = _isActive ? Palette.yellow : Palette.inkFaint;

    return InkWell(
      onTap: _onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: .min,
          children: [
            Icon(_icon, size: 24, color: color),
            const SizedBox(height: 3),
            // Scaled down to its fifth of the bar rather than cut: five tabs
            // share a phone's width, and the longest name read "Tourname…"
            // on every page (EG-721). A name is only ever a little too long,
            // so it only ever shrinks a little.
            FittedBox(
              fit: .scaleDown,
              child: Text(
                _label,
                maxLines: 1,
                style: AppText.badge.copyWith(fontSize: 11, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

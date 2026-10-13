import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

class MainMenu extends ConsumerWidget {
  const MainMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final currentLocation = router.routerDelegate.currentConfiguration.uri.path;
    final menu = context.t.shell.mainMenu;

    return SizedBox(
      height: 40,
      child: Row(
        mainAxisSize: .min,
        spacing: 6,
        children: [
          _NavLink(
            label: menu.puzzles,
            active: currentLocation.startsWith('/puzzles'),
            onPressed: () => router.go('/puzzles'),
          ),
          _NavLink(
            label: menu.play,
            active: currentLocation == '/',
            onPressed: () => router.go('/'),
          ),
          _NavLink(
            label: menu.players,
            active: currentLocation == '/players',
            onPressed: () => router.go('/players'),
          ),
          _NavLink(
            key: E2eKeys.navTournaments,
            label: menu.tournaments,
            active: currentLocation.startsWith('/tournament'),
            onPressed: () => router.go('/tournaments'),
          ),
          _NavLink(
            label: menu.watch,
            active: currentLocation == '/watch',
            onPressed: () => router.go('/watch'),
          ),
        ],
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({
    super.key,
    required this._label,
    required this._onPressed,
    this._active = false,
  });

  final String _label;
  final VoidCallback _onPressed;
  final bool _active;

  @override
  Widget build(BuildContext context) {
    final primary = context.colorScheme.primary;

    final foreground = WidgetStateProperty.resolveWith<Color>((states) {
      if (_active) {
        return primary;
      }

      return states.contains(WidgetState.hovered)
          ? Palette.ink
          : Palette.inkDim;
    });

    return TextButton(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: _active ? primary.withValues(alpha: 0.12) : null,
        textStyle: context.textTheme.labelLarge?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ).copyWith(foregroundColor: foreground),
      onPressed: _onPressed,
      child: Text(_label),
    );
  }
}
